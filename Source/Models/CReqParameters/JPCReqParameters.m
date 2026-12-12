//
//  JPCReqParameters.m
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

#import "JPCReqParameters.h"

NS_ASSUME_NONNULL_BEGIN

static NSString *_Nullable nonEmptyString(id _Nullable value) {
    return [value isKindOfClass:NSString.class] && [value length] > 0 ? value : nil;
}

@implementation JPCReqParameters

- (nullable instancetype)initWithString:(nullable NSString *)cReq {
    if (self = [super init]) {
        NSDictionary *json = [JPCReqParameters dictionaryFromBase64URLString:nonEmptyString(cReq)];

        _messageType = nonEmptyString(json[@"messageType"]);
        _messageVersion = nonEmptyString(json[@"messageVersion"]);
        _threeDSServerTransID = nonEmptyString(json[@"threeDSServerTransID"]);
        _acsTransID = nonEmptyString(json[@"acsTransID"]);

        if (!_threeDSServerTransID || !_acsTransID) {
            return nil; // a challenge cannot be started without both transaction IDs
        }
    }

    return self;
}

+ (nullable NSDictionary *)dictionaryFromBase64URLString:(nullable NSString *)string {
    if (!string) {
        return nil;
    }

    NSString *base64 = [string stringByReplacingOccurrencesOfString:@"-" withString:@"+"];
    base64 = [base64 stringByReplacingOccurrencesOfString:@"_" withString:@"/"];

    switch (base64.length % 4) {
        case 0:
            break; // no padding
        case 2:
            base64 = [base64 stringByAppendingString:@"=="]; // pad with 2
            break;
        case 3:
            base64 = [base64 stringByAppendingString:@"="]; // pad with 1
            break;
        default:
            return nil; // invalid base64url string
    }

    NSData *data = [[NSData alloc] initWithBase64EncodedString:base64 options:0];
    if (!data) {
        return nil;
    }

    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    return [json isKindOfClass:NSDictionary.class] ? json : nil;
}

@end

NS_ASSUME_NONNULL_END
