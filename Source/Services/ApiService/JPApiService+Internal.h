//
//  JPApiService+Internal.h
//  JudoKit_iOS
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

// Requests the SDK sends on the client's behalf. Clients use JPCardTransactionService and
// JudoKit instead, which build these requests and handle 3D Secure.

#import "JPApiService.h"
#import "Typedefs.h"
#import <Foundation/Foundation.h>

@class JPPaymentRequest,
    JPPreAuthRequest,
    JPTokenRequest,
    JPPreAuthTokenRequest,
    JPApplePayRequest,
    JPPreAuthApplePayRequest,
    JPCheckCardRequest,
    JPSaveCardRequest,
    JPComplete3DS2Request;

@interface JPApiService (Internal)

/**
 * A method that invokes a payment transaction
 *
 * @param request - an instance of JPPaymentRequest describing the payment request
 * @param completion - the completion block that contains the optional JPResponse or JPError
 */
- (void)invokePaymentWithRequest:(nonnull JPPaymentRequest *)request
                   andCompletion:(nonnull JPCompletionBlock)completion __attribute__((swift_async(none)));

/**
 * A method that invokes a pre-auth transaction
 *
 * @param request - an instance of JPPreAuthRequest describing the pre-auth request
 * @param completion - the completion block that contains the optional JPResponse or JPError
 */
- (void)invokePreAuthPaymentWithRequest:(nonnull JPPreAuthRequest *)request
                          andCompletion:(nonnull JPCompletionBlock)completion __attribute__((swift_async(none)));

/**
 * A method that invokes a token payment transaction
 *
 * @param request - an instance of JPTokenRequest describing the token payment request
 * @param completion - the completion block that contains the optional JPResponse or JPError
 */
- (void)invokeTokenPaymentWithRequest:(nonnull JPTokenRequest *)request
                        andCompletion:(nonnull JPCompletionBlock)completion __attribute__((swift_async(none)));

/**
 * A method that invokes a token pre-auth transaction
 *
 * @param request - an instance of JPPreAuthTokenRequest describing the token pre-auth request
 * @param completion - the completion block that contains the optional JPResponse or JPError
 */
- (void)invokePreAuthTokenPaymentWithRequest:(nonnull JPPreAuthTokenRequest *)request
                               andCompletion:(nonnull JPCompletionBlock)completion __attribute__((swift_async(none)));

/**
 * A method that invokes a save card transaction
 *
 * @param request - an instance of JPSaveCardRequest describing the save card request
 * @param completion - the completion block that contains the optional JPResponse or JPError
 */
- (void)invokeSaveCardWithRequest:(nonnull JPSaveCardRequest *)request
                    andCompletion:(nonnull JPCompletionBlock)completion __attribute__((swift_async(none)));

/**
 * A method that invokes a check card transaction
 *
 * @param request - an instance of JPCheckCardRequest describing the check card request
 * @param completion - the completion block that contains the optional JPResponse or JPError
 */
- (void)invokeCheckCardWithRequest:(nonnull JPCheckCardRequest *)request
                     andCompletion:(nonnull JPCompletionBlock)completion __attribute__((swift_async(none)));

/**
 * A method that invokes an Apple Pay payment transaction
 *
 * @param request - an instance of JPApplePayRequest describing the Apple Pay request
 * @param completion - the completion block that contains the optional JPResponse or JPError
 */
- (void)invokeApplePayPaymentWithRequest:(nonnull JPApplePayRequest *)request
                           andCompletion:(nonnull JPCompletionBlock)completion __attribute__((swift_async(none)));

/**
 * A method that invokes an Apple Pay pre-auth transaction
 *
 * @param request - an instance of JPPreAuthApplePayRequest describing the Apple Pay request
 * @param completion - the completion block that contains the optional JPResponse or JPError
 */
- (void)invokePreAuthApplePayPaymentWithRequest:(nonnull JPPreAuthApplePayRequest *)request
                                  andCompletion:(nonnull JPCompletionBlock)completion __attribute__((swift_async(none)));

- (void)invokeComplete3dSecureTwoWithReceiptId:(nonnull NSString *)receiptId
                                       request:(nonnull JPComplete3DS2Request *)request
                                 andCompletion:(nonnull JPCompletionBlock)completion __attribute__((swift_async(none)));

@end
