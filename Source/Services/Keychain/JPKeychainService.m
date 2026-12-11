//
//  JPKeychainService.m
//  JudoKit_iOS
//
//  Copyright (c) 2019 Alternative Payments Ltd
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

#import "JPKeychainService.h"

@implementation JPKeychainService

+ (BOOL)checkOSStatus:(OSStatus)status {
    return status == noErr;
}

// The property-list types the SDK stores. Values archived by earlier SDK versions use the same
// types, so they still unarchive.
+ (NSSet<Class> *)storableClasses {
    return [NSSet setWithObjects:NSArray.class, NSDictionary.class, NSString.class, NSNumber.class, nil];
}

+ (NSData *)archivedDataWithObject:(id)object {
    NSError *error = nil;
    NSData *data = [NSKeyedArchiver archivedDataWithRootObject:object requiringSecureCoding:YES error:&error];
    if (!data) {
        NSLog(@"Archiving failed with error %@", error);
    }
    return data;
}

+ (id)objectWithArchivedData:(NSData *)data {
    NSError *error = nil;
    id object = [NSKeyedUnarchiver unarchivedObjectOfClasses:self.storableClasses fromData:data error:&error];
    if (!object) {
        NSLog(@"Unarchiving failed with error %@", error);
    }
    return object;
}

+ (NSMutableDictionary *)keychainQueryForKey:(NSString *)key {
    return [@{(__bridge id)kSecClass : (__bridge id)kSecClassGenericPassword,
              (__bridge id)kSecAttrService : key,
              (__bridge id)kSecAttrAccount : key,
              (__bridge id)kSecAttrAccessible : (__bridge id)kSecAttrAccessibleAfterFirstUnlock} mutableCopy];
}

+ (BOOL)saveObject:(id)object forKey:(NSString *)key {
    // Archive first, so a failure leaves the stored value untouched.
    NSData *data = [self archivedDataWithObject:object];
    if (!data) {
        return NO;
    }

    NSMutableDictionary *keychainQuery = [self keychainQueryForKey:key];
    [self deleteObjectForKey:key];

    [keychainQuery setObject:data forKey:(__bridge id)kSecValueData];
    return [self checkOSStatus:SecItemAdd((__bridge CFDictionaryRef)keychainQuery, NULL)];
}

+ (id)getObjectForKey:(NSString *)key {
    id object = nil;

    NSMutableDictionary *keychainQuery = [self keychainQueryForKey:key];

    [keychainQuery setObject:(__bridge id)kCFBooleanTrue forKey:(__bridge id)kSecReturnData];
    [keychainQuery setObject:(__bridge id)kSecMatchLimitOne forKey:(__bridge id)kSecMatchLimit];

    CFDataRef keyData = NULL;

    if ([self checkOSStatus:SecItemCopyMatching((__bridge CFDictionaryRef)keychainQuery, (CFTypeRef *)&keyData)]) {
        object = [self objectWithArchivedData:(__bridge NSData *)keyData];
    }

    if (keyData) {
        CFRelease(keyData);
    }

    return object;
}

+ (BOOL)deleteObjectForKey:(NSString *)key {
    NSMutableDictionary *keychainQuery = [self keychainQueryForKey:key];
    return [self checkOSStatus:SecItemDelete((__bridge CFDictionaryRef)keychainQuery)];
}

@end
