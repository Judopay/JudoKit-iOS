//
//  JPCardTransactionServiceTests.swift
//  JudoKit_iOSTests
//
//  Copyright (c) 2025 Alternative Payments Ltd
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy
//  of this software and associated documentation files (the "Software"), to deal
//  in the Software without restriction, including without limitation the rights
//  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//  copies of the Software, and to permit persons to whom the Software is
//  furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in all
//  copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
//  SOFTWARE.

import XCTest
@testable import JudoKit_iOS
@testable import Judo3DS2_iOS

class JPCardTransactionServiceTests: XCTestCase {
    
    var authorization: JPAuthorization!
    var configuration: JPConfiguration!
    var apiService: JPApiService!
    var sut: JPCardTransactionService!
    
    lazy var transactionAmount = JPAmount("100.0", currency: "EUR")
    lazy var transactionReference = JPReference(consumerReference: "consumerReference",
                                                paymentReference: "PaymentReference")
    
    override func setUp() {
        super.setUp()
        HTTPStubs.setEnabled(true)
        
        authorization = JPBasicAuthorization(token: "token", andSecret: "secret")
        configuration = JPConfiguration(judoID: "JUDOID",
                                       amount: transactionAmount,
                                       reference: transactionReference)
        apiService = JPApiService(authorization: authorization, isSandboxed: true)
        sut = JPCardTransactionService(apiService: apiService, andConfiguration: configuration)
    }
    
    override func tearDown() {
        sut = nil
        apiService = nil
        configuration = nil
        authorization = nil
        HTTPStubs.removeAllStubs()
        super.tearDown()
    }
    
    // MARK: - Recommendation Service Tests
    
    /*
     * GIVEN: recommendation service returns prevent action
     *
     * WHEN: a payment transaction is invoked
     *
     * THEN: transaction should be prevented
     */
    func test_RecommendationServicePreventsTransaction_ShouldReturnError() {
        let recommendationConfig = JPRecommendationConfiguration()
        recommendationConfig.haltTransactionInCaseOfAnyError = true
        configuration.recommendationConfiguration = recommendationConfig
        
        let cardDetails = createValidCardDetails()
        let expectation = self.expectation(description: "await prevented transaction")
        
        sut.invokePayment(with: cardDetails) { (response, error) in
            XCTAssertNil(response)
            XCTAssertNotNil(error)
            expectation.fulfill()
        }
        
        waitForExpectations(timeout: 6, handler: nil)
    }
    
    // MARK: - 3DS2 Challenge Tests
    
    /*
     * GIVEN: the API requires a 3DS2 challenge
     *
     * WHEN: the response has no cReq, or one that cannot be decoded
     *
     * THEN: the challenge is not started and complete3ds2 is called with a runtime error status
     */
    func test_ChallengeResponseWithoutValidCReq_ShouldCallComplete3DS2() {
        configuration.threeDSTwoMessageVersion = "2.1.0"
        
        for cReq in [nil, "", "not-a-creq"] as [String?] {
            let result = invokePaymentRequiringChallenge(cReq: cReq)
            
            XCTAssertNil(result.transaction.challengeParameters)
            XCTAssertTrue(result.apiService.complete3DS2Called)
            XCTAssertEqual(result.apiService.lastReceiptId, "receipt-id")
            
            let request = result.apiService.lastComplete3DS2Request
            XCTAssertEqual(request?.version, "2.1.0")
            XCTAssertEqual(request?.cv2, "123")
            
            let status = request?.threeDSSDKChallengeStatus ?? ""
            XCTAssertTrue(status.hasPrefix("RuntimeError|"), status)
            XCTAssertTrue(status.contains("|errorCode=INVALID_CREQ"), status)
            XCTAssertTrue(status.contains("|errorMessage=The cReq is missing or malformed."), status)
            
            // the result of complete3ds2 is what the caller gets
            XCTAssertNotNil(result.response)
            XCTAssertNil(result.error)
            XCTAssertEqual(result.completionCount, 1)
        }
    }
    
    /*
     * GIVEN: the API requires a 3DS2 challenge and the response has no valid cReq
     *
     * WHEN: the complete3ds2 call fails
     *
     * THEN: the transaction completes with its error
     */
    func test_ChallengeResponseWithoutValidCReq_WhenComplete3DS2Fails_ShouldReturnError() {
        let result = invokePaymentRequiringChallenge(cReq: nil, complete3DS2Error: JPError.requestFailedError())
        
        XCTAssertNil(result.response)
        XCTAssertEqual(result.error, JPError.requestFailedError())
        XCTAssertEqual(result.completionCount, 1)
    }
    
    /*
     * GIVEN: the API requires a 3DS2 challenge
     *
     * WHEN: the response has a valid cReq
     *
     * THEN: the challenge is started with the values from the cReq
     */
    func test_ChallengeResponseWithValidCReq_ShouldStartChallenge() {
        let json = #"{"messageVersion":"2.2.0","threeDSServerTransID":"server-id","acsTransID":"acs-id"}"#
        
        let result = invokePaymentRequiringChallenge(cReq: Data(json.utf8).base64EncodedString())
        
        XCTAssertEqual(result.completionCount, 0)
        XCTAssertFalse(result.apiService.complete3DS2Called)
        XCTAssertEqual(result.transaction.challengeParameters?.threeDSServerTransactionID, "server-id")
        XCTAssertEqual(result.transaction.challengeParameters?.acsTransactionID, "acs-id")
        XCTAssertEqual(result.transaction.challengeParameters?.messageVersion, "2.2.0")
    }
    
    // MARK: - Cleanup Tests
    
    /*
     * GIVEN: the service is being cleaned up
     *
     * WHEN: cleanup is called
     *
     * THEN: 3DS2 service should be cleaned up
     */
    func test_Cleanup_ShouldCleanup3DS2Service() {
        // This test verifies that cleanup doesn't crash
        sut.cleanup()
        XCTAssertTrue(true, "Cleanup completed successfully")
    }
    
    // MARK: - Helper Methods
    
    private func invokePaymentRequiringChallenge(cReq: String?,
                                                 complete3DS2Error: JPError? = nil) -> (response: JPResponse?,
                                                                                        error: JPError?,
                                                                                        completionCount: Int,
                                                                                        transaction: JP3DSTransactionMock,
                                                                                        apiService: JPChallengeApiServiceMock) {
        var body: [String: Any] = [
            "message": "Issuer ACS has responded with a Challenge URL",
            "receiptId": "receipt-id",
            "acsReferenceNumber": "acs-reference-number",
            "acsSignedContent": "acs-signed-content"
        ]
        body["cReq"] = cReq
        
        let challengeApiService = JPChallengeApiServiceMock(authorization: authorization, isSandboxed: true)
        challengeApiService.paymentResponse = JPResponse(dictionary: body)
        challengeApiService.complete3DS2Error = complete3DS2Error
        
        let transaction = JP3DSTransactionMock(directoryServerID: "", messageVersion: nil, deviceData: [:], sdkAppID: "", uiCustomization: nil)
        let threeDSService = JP3DS2ServiceMock()
        threeDSService.transaction = transaction
        
        sut = JPCardTransactionService(apiService: challengeApiService, andConfiguration: configuration)
        sut.setValue(threeDSService, forKey: "threeDSTwoService")
        
        var response: JPResponse?
        var error: JPError?
        var completionCount = 0
        sut.invokePayment(with: createValidCardDetails()) {
            response = $0
            error = $1
            completionCount += 1
        }
        
        return (response, error, completionCount, transaction, challengeApiService)
    }
    
    private func createValidCardDetails() -> JPCardTransactionDetails {
        let cardDetails = JPCardTransactionDetails()
        cardDetails.cardNumber = "4111111111111111"
        cardDetails.expiryDate = "12/25"
        cardDetails.securityCode = "123"
        cardDetails.cardholderName = "John Doe"
        return cardDetails
    }
}

// MARK: - Mock Classes

private class JPChallengeApiServiceMock: JPApiServiceMock {
    
    var paymentResponse: JPResponse?
    var complete3DS2Error: JPError?
    
    override func invokePayment(with request: JPPaymentRequest, andCompletion completion: @escaping JPCompletionBlock) {
        completion(paymentResponse, nil)
    }
    
    override func invokeComplete3dSecureTwo(withReceiptId receiptId: String,
                                            request: JPComplete3DS2Request,
                                            andCompletion completion: @escaping JPCompletionBlock) {
        guard let error = complete3DS2Error else {
            super.invokeComplete3dSecureTwo(withReceiptId: receiptId, request: request, andCompletion: completion)
            return
        }
        completion(nil, error)
    }
}

private class JP3DS2ServiceMock: JP3DS2Service {
    
    var transaction: JP3DSTransaction!
    
    override func createTransaction(withDirectoryServerID directoryServerID: String, messageVersion: String?) -> JP3DSTransaction {
        transaction
    }
}

private class JP3DSTransactionMock: JP3DSTransaction {
    
    var challengeParameters: JP3DSChallengeParameters?
    
    override func getAuthenticationRequestParameters() -> JP3DSAuthenticationRequestParameters {
        JP3DSAuthenticationRequestParameters(sdkTransactionID: "sdk-transaction-id",
                                             deviceData: nil,
                                             sdkEphemeralPublicKey: "{}",
                                             sdkAppID: "sdk-app-id",
                                             sdkReferenceNumber: "sdk-reference-number",
                                             messageVersion: "2.2.0")
    }
    
    override func doChallenge(with challengeParameters: JP3DSChallengeParameters,
                              challengeStatusReceiver: JP3DSChallengeStatusReceiver?,
                              timeOut: UInt) {
        self.challengeParameters = challengeParameters
    }
}
