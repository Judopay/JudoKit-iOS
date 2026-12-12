//
//  JPCReqParameters.h
//  JudoKit_iOS
//
//  Copyright (c) 2022 Alternative Payments Ltd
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

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface JPCReqParameters : NSObject

@property (nonatomic, readonly, nullable) NSString *messageType;
@property (nonatomic, readonly, nullable) NSString *messageVersion;
@property (nonatomic, readonly) NSString *threeDSServerTransID;
@property (nonatomic, readonly) NSString *acsTransID;

/**
 * Decodes a base64url encoded challenge request.
 *
 * Returns nil if the value is missing, cannot be decoded, or does not contain the
 * 3DS Server and ACS transaction IDs that are required to start a challenge.
 */
- (nullable instancetype)initWithString:(nullable NSString *)cReq;

@end

NS_ASSUME_NONNULL_END
