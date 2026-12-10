# JudoKit-iOS

[![Swift Package Manager](https://img.shields.io/badge/SPM-compatible-brightgreen.svg)](https://swift.org/package-manager/)
[![GitHub release](https://img.shields.io/github/v/release/Judopay/JudoKit-iOS)](https://github.com/Judopay/JudoKit-iOS/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)
[![Platform](https://img.shields.io/badge/platform-iOS%2015%2B-lightgrey.svg)](https://developer.apple.com/ios/)
[![GitHub Actions](https://github.com/Judopay/JudoKit-iOS/actions/workflows/build-test-sdk.yml/badge.svg)](https://github.com/Judopay/JudoKit-iOS/actions/workflows/build-test-sdk.yml)

JudoKit-iOS is a framework for adding easy, fast and secure payments to your iOS app with Judopay. It contains a complete in-app payments and security toolkit that makes integration simple and quick.

Use the built-in UI components for card data capture. They keep your [PCI scope](https://www.pcisecuritystandards.org/pci_security/completing_self_assessment) small, and you can theme or customize them to match the look and feel of your app.

## Requirements

| | Minimum |
| --- | --- |
| iOS | 15.0 |
| Swift tools | 5.6 |
| Xcode | 14 |

## Installation

JudoKit-iOS is distributed with [Swift Package Manager](https://swift.org/package-manager/).

> [!IMPORTANT]
> **CocoaPods users:** the CocoaPods trunk is now read-only, so new versions of JudoKit-iOS are no longer published there. To keep receiving updates, remove `JudoKit-iOS` from your `Podfile`, run `pod install`, and add the package with Swift Package Manager as described below.

### Xcode

1. Go to **File → Add Package Dependencies…**
2. Enter `https://github.com/Judopay/JudoKit-iOS`
3. Choose a version rule and add the `JudoKit_iOS` library to your app target.

### Package.swift

```swift
dependencies: [
    .package(url: "https://github.com/Judopay/JudoKit-iOS", from: "6.6.0")
],
targets: [
    .target(
        name: "YourApp",
        dependencies: [
            .product(name: "JudoKit_iOS", package: "JudoKit-iOS")
        ])
]
```

## Sandbox vs. production

`JudoKit` runs against the **production** environment by default. Turn on the sandbox while you develop and test:

```swift
judoKit.isSandboxed = true
```

## Usage

```swift
import JudoKit_iOS

let authorization = JPSessionAuthorization(token: "your-judo-token",
                                           andPaymentSession: "your-payment-session")

let judoKit = JudoKit(authorization: authorization)
judoKit?.isSandboxed = true

let amount = JPAmount(amount: "1.50", currency: "GBP")
let reference = JPReference(consumerReference: "your-consumer-reference",
                            paymentReference: "your-payment-reference")
let configuration = JPConfiguration(judoID: "123456", amount: amount, reference: reference)

judoKit?.invokeTransaction(with: .payment, configuration: configuration) { response, error in
    if let error = error {
        print(error)
    } else if let response = response {
        print(response)
    }
}
```

### Available methods

| Method | Description |
| --- | --- |
| `invokeTransaction(with:configuration:completion:)` | Opens the card entry UI for a payment, pre-auth, save card or check card. |
| `transactionViewController(with:configuration:completion:)` | Returns the card entry view controller, so you can present it yourself. |
| `invokeTokenTransaction(with:configuration:details:completion:)` | Makes a payment or pre-auth with a saved card token. |
| `invokeApplePay(with:configuration:completion:)` | Starts an Apple Pay payment or pre-auth. Needs `applePayConfiguration`. |
| `JudoKit.isApplePayAvailable(with:)` | Checks whether Apple Pay can be used with the given configuration. |
| `invokePaymentMethodScreen(with:configuration:completion:)` | Opens the payment method screen (cards and Apple Pay). |
| `paymentMethodViewController(with:configuration:completion:)` | Returns the payment method view controller, so you can present it yourself. |
| `fetchTransaction(withReceiptId:completion:)` | Fetches the details of a transaction by its receipt ID. |

All transaction methods call their completion block with a `JPResponse` on success or a `JPError` on failure.

## Example

Below is a simple example that shows the basic usage of the library.

```swift
import JudoKit_iOS
import UIKit

final class CheckoutViewController: UIViewController {

    private lazy var judoKit: JudoKit? = {
        let authorization = JPSessionAuthorization(token: "your-judo-token",
                                                   andPaymentSession: "your-payment-session")
        let judoKit = JudoKit(authorization: authorization)
        judoKit?.isSandboxed = true
        return judoKit
    }()

    override func viewDidLoad() {
        super.viewDidLoad()

        let button = UIButton(type: .system)
        button.setTitle("Invoke JudoKit", for: .normal)
        button.addTarget(self, action: #selector(invokeJudoKit), for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(button)

        NSLayoutConstraint.activate([
            button.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            button.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    @objc private func invokeJudoKit() {
        let amount = JPAmount(amount: "1.50", currency: "GBP")
        let reference = JPReference(consumerReference: "your-consumer-reference",
                                    paymentReference: "your-payment-reference")
        let configuration = JPConfiguration(judoID: "123456", amount: amount, reference: reference)

        judoKit?.invokeTransaction(with: .payment, configuration: configuration) { response, error in
            if let error = error {
                print(error)
            } else if let response = response {
                print(response)
            }
        }
    }
}
```

For complete integrations, see the [Swift](Examples/SwiftExampleApp) and [Objective-C](Examples/ObjectiveCExampleApp) example apps.

## See also

- [JudoKit-iOS documentation](https://docs.judopay.com/ios)
- [Judopay Transaction API documentation](https://docs.judopay.com/api-reference)
- [JudoKit-Android](https://github.com/Judopay/JudoKit-Android)
- [JudoKit-ReactNative](https://github.com/Judopay/JudoKit-ReactNative)

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
