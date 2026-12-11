//
//  JPCReqParametersTests.swift
//  JudoKit_iOSTests
//
//  Copyright (c) 2026 Alternative Payments Ltd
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

class JPCReqParametersTests: XCTestCase {

    private let validJSON = #"{"messageType":"CReq","messageVersion":"2.2.0","threeDSServerTransID":"server-id","acsTransID":"acs-id"}"#

    /*
     * GIVEN: a valid base64url encoded cReq
     * WHEN: it is decoded
     * THEN: all the fields are populated
     */
    func test_ValidCReq_ShouldPopulateFields() {
        let sut = JPCReqParameters(string: base64URL(validJSON))

        XCTAssertEqual(sut?.messageType, "CReq")
        XCTAssertEqual(sut?.messageVersion, "2.2.0")
        XCTAssertEqual(sut?.threeDSServerTransID, "server-id")
        XCTAssertEqual(sut?.acsTransID, "acs-id")
    }

    /*
     * GIVEN: cReq values of every valid unpadded length, as well as padded ones
     * WHEN: they are decoded
     * THEN: the padding is handled
     */
    func test_CReqPadding_ShouldBeHandled() {
        for suffix in ["", " ", "  "] {
            let json = validJSON + suffix
            XCTAssertNotNil(JPCReqParameters(string: base64URL(json)))
            XCTAssertNotNil(JPCReqParameters(string: Data(json.utf8).base64EncodedString()))
        }
    }

    /*
     * GIVEN: a cReq whose encoding contains the base64url specific characters
     * WHEN: it is decoded
     * THEN: it is not rejected
     */
    func test_Base64URLCharacters_ShouldBeDecoded() {
        let cReq = base64URL(#"{"threeDSServerTransID":"~~~???>>>","acsTransID":" ~~~???>>>"}"#)
        XCTAssertTrue(cReq.contains("-"))
        XCTAssertTrue(cReq.contains("_"))

        let sut = JPCReqParameters(string: cReq)

        XCTAssertEqual(sut?.threeDSServerTransID, "~~~???>>>")
        XCTAssertEqual(sut?.acsTransID, " ~~~???>>>")
    }

    /*
     * GIVEN: a cReq without a message version
     * WHEN: it is decoded
     * THEN: the version is nil, so that the caller can fall back to the configured one
     */
    func test_MissingMessageVersion_ShouldStillBeValid() {
        let sut = JPCReqParameters(string: base64URL(#"{"threeDSServerTransID":"a","acsTransID":"b"}"#))

        XCTAssertNotNil(sut)
        XCTAssertNil(sut?.messageVersion)
    }

    /*
     * GIVEN: a missing cReq
     * WHEN: it is decoded
     * THEN: nil is returned
     */
    func test_MissingCReq_ShouldReturnNil() {
        XCTAssertNil(JPCReqParameters(string: nil))
        XCTAssertNil(JPCReqParameters(string: ""))
    }

    /*
     * GIVEN: a cReq that is not base64 encoded JSON object
     * WHEN: it is decoded
     * THEN: nil is returned
     */
    func test_MalformedCReq_ShouldReturnNil() {
        XCTAssertNil(JPCReqParameters(string: "abcde"), "invalid length")
        XCTAssertNil(JPCReqParameters(string: "!@#$"), "invalid characters")
        XCTAssertNil(JPCReqParameters(string: base64URL("not json")))
        XCTAssertNil(JPCReqParameters(string: base64URL("[1, 2]")))
        XCTAssertNil(JPCReqParameters(string: base64URL("null")))
    }

    /*
     * GIVEN: a cReq without usable transaction IDs
     * WHEN: it is decoded
     * THEN: nil is returned
     */
    func test_InvalidTransactionIDs_ShouldReturnNil() {
        let payloads = [
            "{}",
            #"{"threeDSServerTransID":"a"}"#,
            #"{"acsTransID":"b"}"#,
            #"{"threeDSServerTransID":"","acsTransID":"b"}"#,
            #"{"threeDSServerTransID":"a","acsTransID":null}"#,
            #"{"threeDSServerTransID":1,"acsTransID":"b"}"#
        ]

        for payload in payloads {
            XCTAssertNil(JPCReqParameters(string: base64URL(payload)), payload)
        }
    }

    /*
     * GIVEN: an API response with a missing or non-string cReq
     * WHEN: the cReq parameters are requested
     * THEN: nil is returned
     */
    func test_ResponseWithoutUsableCReq_ShouldReturnNilParameters() {
        XCTAssertNil(JPResponse(dictionary: [:]).cReqParameters())
        XCTAssertNil(JPResponse(dictionary: ["cReq": NSNull()]).cReqParameters())
        XCTAssertNil(JPResponse(dictionary: ["cReq": 42]).cReqParameters())
    }

    private func base64URL(_ string: String) -> String {
        Data(string.utf8).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
