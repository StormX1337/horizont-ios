# Lanes for the Horizont iOS app. Certificate, app IDs and profiles are made through the App Store Connect API.
require "openssl"
require "base64"

HORIZONT_BUNDLE = "eu.horizontmc.chat"
HORIZONT_TARGETS = {
  "Runner" => HORIZONT_BUNDLE,
  "BroadcastExtension" => "#{HORIZONT_BUNDLE}.BroadcastExtension",
  "NotificationService" => "#{HORIZONT_BUNDLE}.NotificationService",
  "ShareExtension" => "#{HORIZONT_BUNDLE}.ShareExtension"
}.freeze
HORIZONT_CAPABILITIES = {
  "Runner" => %w[PUSH_NOTIFICATIONS APP_GROUPS USERNOTIFICATIONS_COMMUNICATION],
  "BroadcastExtension" => %w[APP_GROUPS],
  "NotificationService" => %w[APP_GROUPS USERNOTIFICATIONS_COMMUNICATION],
  "ShareExtension" => %w[APP_GROUPS]
}.freeze

def horizont_api_key
  key = app_store_connect_api_key(
    key_id: ENV.fetch("APPSTORE_KEY_ID").strip,
    issuer_id: ENV.fetch("APPSTORE_ISSUER_ID").strip,
    key_content: ENV.fetch("APPSTORE_PRIVATE_KEY")
  )
  Spaceship::ConnectAPI.token = Spaceship::ConnectAPI::Token.from(hash: key)
  key
end

# Reuses the certificate that belongs to SIGNING_KEY, or asks Apple for one.
def horizont_certificate(signing_key)
  type = Spaceship::ConnectAPI::Certificate::CertificateType::DISTRIBUTION
  existing = Spaceship::ConnectAPI::Certificate.all(filter: { certificateType: type }).find do |candidate|
    x509 = OpenSSL::X509::Certificate.new(Base64.decode64(candidate.certificate_content))
    x509.public_key.to_der == signing_key.public_key.to_der && x509.not_after > Time.now + 86_400
  end
  return existing if existing

  csr = OpenSSL::X509::Request.new
  csr.version = 0
  csr.subject = OpenSSL::X509::Name.new([["CN", "Horizont", OpenSSL::ASN1::UTF8STRING]])
  csr.public_key = signing_key.public_key
  csr.sign(signing_key, OpenSSL::Digest.new("SHA256"))
  Spaceship::ConnectAPI::Certificate.create(certificate_type: type, csr_content: csr.to_pem)
end

def horizont_import_certificate(certificate, signing_key)
  setup_ci(force: true)
  dir = Dir.mktmpdir
  cert_path = File.join(dir, "distribution.cer")
  key_path = File.join(dir, "distribution.pem")
  File.binwrite(cert_path, Base64.decode64(certificate.certificate_content))
  File.write(key_path, signing_key.to_pem, perm: 0o600)
  [cert_path, key_path].each do |path|
    import_certificate(
      certificate_path: path,
      keychain_name: ENV.fetch("MATCH_KEYCHAIN_NAME"),
      keychain_password: ENV.fetch("MATCH_KEYCHAIN_PASSWORD", "")
    )
  end
ensure
  FileUtils.rm_rf(dir) if dir
end

platform :ios do
  desc "Create the four app IDs with their capabilities"
  lane :horizont_setup do
    horizont_api_key
    HORIZONT_TARGETS.each do |target, identifier|
      bundle = Spaceship::ConnectAPI::BundleId.find(identifier)
      bundle ||= Spaceship::ConnectAPI::BundleId.create(
        name: "Horizont #{target}", platform: "IOS", identifier: identifier
      )
      present = Spaceship::ConnectAPI::BundleIdCapability.all(bundle_id_id: bundle.id).map(&:capability_type)
      (HORIZONT_CAPABILITIES.fetch(target) - present).each do |capability|
        Spaceship::ConnectAPI::BundleIdCapability.create(bundle_id_id: bundle.id, capability_type: capability)
      end
      UI.success("#{identifier} is ready")
    end
    UI.important("Next: create the group group.#{HORIZONT_BUNDLE} and assign it to all four app IDs.")
  end

  desc "Build the Horizont app and upload it to TestFlight"
  lane :horizont_testflight do
    api_key = horizont_api_key
    signing_key = OpenSSL::PKey::RSA.new(ENV.fetch("SIGNING_KEY"))
    certificate = horizont_certificate(signing_key)
    horizont_import_certificate(certificate, signing_key)

    profiles = HORIZONT_TARGETS.to_h do |target, identifier|
      sigh(
        api_key: api_key,
        app_identifier: identifier,
        cert_id: certificate.id,
        provisioning_name: "Horizont #{target} #{certificate.id}",
        force: true,
        filename: "#{target}.mobileprovision",
        output_path: File.join(project_root_path, "build/profiles")
      )
      path = lane_context[SharedValues::SIGH_PROFILE_PATH]
      update_project_provisioning(
        xcodeproj: "ios/Runner.xcodeproj",
        profile: path,
        target_filter: "^#{target}$",
        build_configuration: "Release-stable",
        code_signing_identity: "Apple Distribution"
      )
      [identifier, lane_context[SharedValues::SIGH_UUID]]
    end

    build_name = flutter_marketing_version
    build_number = next_testflight_build_number(api_key: api_key, app_identifier: HORIZONT_BUNDLE)
    team_id = ENV.fetch("APPLE_TEAM_ID").strip
    cocoapods(podfile: "ios/Podfile", clean_install: true)
    sh(
      "flutter", "build", "ios", "--release", "--flavor", "stable", "--no-codesign",
      "--build-name", build_name, "--build-number", build_number.to_s,
      "--dart-define=APP_ENVIRONMENT=stable",
      "--dart-define=PUSH_PROVIDER=apns",
      "--dart-define=OBSERVABILITY_REPORTING=false",
      "--dart-define=BUILD_TIMESTAMP=#{Time.now.utc.iso8601}"
    )
    build_app(
      workspace: "ios/Runner.xcworkspace",
      scheme: "stable",
      configuration: "Release-stable",
      clean: true,
      output_directory: "build/ios/ipa",
      export_method: "app-store",
      codesigning_identity: "Apple Distribution",
      export_options: {
        signingStyle: "manual",
        teamID: team_id,
        signingCertificate: "Apple Distribution",
        provisioningProfiles: profiles
      },
      xcargs: "DEVELOPMENT_TEAM=#{team_id} FLUTTER_BUILD_NAME=#{build_name} " \
              "FLUTTER_BUILD_NUMBER=#{build_number} CODE_SIGN_STYLE=Manual"
    )
    assert_ios_bundle_ready(lane_context[SharedValues::IPA_OUTPUT_PATH])
    upload_to_testflight(
      api_key: api_key,
      ipa: lane_context[SharedValues::IPA_OUTPUT_PATH],
      skip_waiting_for_build_processing: true
    )
  end
end
