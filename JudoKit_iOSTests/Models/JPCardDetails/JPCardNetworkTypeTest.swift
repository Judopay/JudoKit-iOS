//
//  JPCardNetworkTypeTest.swift
//  JudoKit_iOSTests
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

import XCTest
// Not @testable: the mapping must be reachable through the public module.
import JudoKit_iOS

class JPCardNetworkTypeTest: XCTestCase {

    /*
     * GIVEN: every card type number the Judopay API returns
     *
     * WHEN: mapping it with JPCardNetworkType(judoCardType:)
     *
     * THEN: it should return the card network the number belongs to
     */
    func test_InitWithJudoCardType_WhenKnown_ShouldReturnNetwork() {
        let expected: [Int: JPCardNetworkType] = [
            1: .visa, 3: .visa, 11: .visa, 13: .visa,
            2: .masterCard, 12: .masterCard,
            10: .maestro,
            8: .AMEX,
            7: .chinaUnionPay,
            9: .JCB,
            14: .discover,
            17: .dinersClub
        ]

        for (judoCardType, network) in expected {
            XCTAssertEqual(JPCardNetworkType(judoCardType: judoCardType), network, "card type \(judoCardType)")
        }
    }

    /*
     * GIVEN: card type numbers the Judopay API does not use
     *
     * WHEN: mapping them with JPCardNetworkType(judoCardType:)
     *
     * THEN: it should return an unknown network
     */
    func test_InitWithJudoCardType_WhenUnknown_ShouldReturnUnknown() {
        for judoCardType in [0, 4, 5, 6, 15, 16, 18, -1, 999] {
            XCTAssertEqual(JPCardNetworkType(judoCardType: judoCardType).rawValue,
                           JPCardNetworkType.RawValue(0),
                           "card type \(judoCardType)")
        }
    }
}
