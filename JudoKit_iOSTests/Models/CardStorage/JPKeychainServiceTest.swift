//
//  JPKeychainServiceTest.swift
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

@testable import JudoKit_iOS
import XCTest

// The unit tests run without a host app, so they have no keychain access. These tests cover how
// values are archived, which is what decides whether stored cards survive an SDK update.
class JPKeychainServiceTest: XCTestCase {

    // The shape JPCardStorage saves: an array of stored card dictionaries.
    private let storedCards: [[String: Any]] = [
        [
            "cardTitle": "Personal",
            "cardPatternType": 1,
            "cardLastFour": "1111",
            "expiryDate": "11/30",
            "cardNetwork": 1,
            "cardToken": "cardToken1",
            "isDefault": true,
            "isSelected": false,
            "cardholderName": "Bob"
        ]
    ]

    /*
     * GIVEN: stored cards
     *
     * WHEN: archiving them and unarchiving the result
     *
     * THEN: they should be unchanged
     */
    func test_ArchivedData_WhenStoredCards_ShouldUnarchiveTheSame() throws {
        let data = try XCTUnwrap(JPKeychainService.archivedData(with: storedCards))

        let unarchived = JPKeychainService.object(withArchivedData: data) as? NSArray
        XCTAssertEqual(unarchived, storedCards as NSArray)
    }

    /*
     * GIVEN: stored cards that an earlier SDK version archived without secure coding
     *
     * WHEN: unarchiving them the way the current SDK reads the keychain
     *
     * THEN: they should still be read, so users keep the cards they saved before updating
     */
    func test_ObjectWithArchivedData_WhenArchivedByEarlierSDKVersion_ShouldReadIt() {
        // Earlier versions used +[NSKeyedArchiver archivedDataWithRootObject:], which produces this.
        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        archiver.encode(storedCards, forKey: NSKeyedArchiveRootObjectKey)
        archiver.finishEncoding()

        let unarchived = JPKeychainService.object(withArchivedData: archiver.encodedData) as? NSArray
        XCTAssertEqual(unarchived, storedCards as NSArray)
    }

    /*
     * GIVEN: a value that does not support secure coding
     *
     * WHEN: archiving it, or saving it
     *
     * THEN: archiving should return nil, and the save should fail before touching the keychain
     */
    func test_ArchivedData_WhenValueNotSecureCodable_ShouldFail() {
        XCTAssertNil(JPKeychainService.archivedData(with: NotSecureCodable()))
        XCTAssertFalse(JPKeychainService.save(NotSecureCodable(), forKey: "JPKeychainServiceTest"))
    }
}

private class NotSecureCodable: NSObject {}
