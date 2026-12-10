#!/bin/bash

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
judo_kit_dir=$(dirname "${script_dir}")

. "$script_dir/helpers.sh"

info "Linting JudoKit source files with clang-format ..."
sh "$script_dir/clang-format.sh" lint

clang_format_script_exit_code="$?"

if [[ "${clang_format_script_exit_code}" != 0 ]]; then
  error "Executing clang-format failed with status code: ${clang_format_script_exit_code}"
fi

ruby "$script_dir/check_public_headers.rb" || exit 1

info "Building JudoKit as a Swift package ..."
# The repo root also holds JudoKit_iOS.xcodeproj, which xcodebuild would pick over Package.swift,
# so build a throwaway consumer package that depends on the SDK by path and imports it, as SPM users do.
spm_check_dir=$(mktemp -d)
trap 'rm -rf "${spm_check_dir}"' EXIT

mkdir -p "${spm_check_dir}/Sources/SPMCheck" "${spm_check_dir}/Sources/SPMCheckObjC/include"

cat > "${spm_check_dir}/Package.swift" <<EOF
// swift-tools-version:5.6
import PackageDescription

let package = Package(
    name: "SPMCheck",
    platforms: [.iOS(.v15)],
    dependencies: [
        .package(path: "${judo_kit_dir}")
    ],
    targets: [
        .target(
            name: "SPMCheck",
            dependencies: [
                .product(name: "JudoKit_iOS", package: "$(basename "${judo_kit_dir}")")
            ]),
        .target(
            name: "SPMCheckObjC",
            dependencies: [
                .product(name: "JudoKit_iOS", package: "$(basename "${judo_kit_dir}")")
            ]),
    ]
)
EOF

cat > "${spm_check_dir}/Sources/SPMCheck/SPMCheck.swift" <<'EOF'
import JudoKit_iOS

func spmCheck() {
    let authorization = JPSessionAuthorization(token: "token", andPaymentSession: "session")
    let judoKit = JudoKit(authorization: authorization)
    judoKit?.isSandboxed = true

    let configuration = JPConfiguration(judoID: "123456",
                                        amount: JPAmount(amount: "1.50", currency: "GBP"),
                                        reference: JPReference(consumerReference: "consumer"))
    judoKit?.invokeTransaction(with: .payment, configuration: configuration) { _, _ in }
}
EOF

# Objective-C clients import the module through a different path than Swift ones, so check both.
cat > "${spm_check_dir}/Sources/SPMCheckObjC/include/SPMCheckObjC.h" <<'EOF'
#import <Foundation/Foundation.h>

@interface SPMCheckObjC : NSObject
@end
EOF

cat > "${spm_check_dir}/Sources/SPMCheckObjC/SPMCheckObjC.m" <<'EOF'
@import JudoKit_iOS;
#import "SPMCheckObjC.h"

@implementation SPMCheckObjC

- (void)spmCheck {
    JPSessionAuthorization *authorization = [JPSessionAuthorization authorizationWithToken:@"token"
                                                                       andPaymentSession:@"session"];
    JudoKit *judoKit = [[JudoKit alloc] initWithAuthorization:authorization];
    judoKit.isSandboxed = YES;
}

@end
EOF

spm_build_log="${spm_check_dir}/build.log"

(cd "${spm_check_dir}" && xcodebuild build \
  -scheme SPMCheck-Package \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "${spm_check_dir}/DerivedData" \
  -skipPackagePluginValidation \
  -quiet) > "${spm_build_log}" 2>&1

spm_build_exit_code="$?"

if [[ "${spm_build_exit_code}" != 0 ]]; then
  cat "${spm_build_log}"
  error "Building JudoKit as a Swift package failed with status code: ${spm_build_exit_code}"
fi

# Clients get one of these per header in include/ that the umbrella does not reach. The package
# itself builds without them, so only a client build shows them.
umbrella_warnings=$(grep -o "umbrella header for module 'JudoKit_iOS' does not include header '[^']*'" "${spm_build_log}" | sort -u)

if [[ -n "${umbrella_warnings}" ]]; then
  echo "${umbrella_warnings}"
  error "Clients importing JudoKit_iOS get the umbrella header warnings above. Run scripts/check_public_headers.rb for details."
fi

info "All looking good ..."