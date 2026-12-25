/* SPDX-License-Identifier: BSD-2-Clause */
/* The Objective-C messages libswiftUniformTypeIdentifiers sends to the class of UniformTypeIdentifiers.framework. */
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

NS_ASSUME_NONNULL_BEGIN

@interface UTType (PearPrivate)
+ (nullable UTType *)_typeWithDeviceModelCode:(NSString *)code enclosureColor:(nullable const void *)color;
@end

/* Swift bridges UTType * to the struct wherever it appears in a signature, so these say NSObject. */
static inline NSObject *_Nullable pear_ut_identifier(NSString *identifier) { return [UTType typeWithIdentifier:identifier]; }
static inline NSObject *_Nullable pear_ut_extension(NSString *ext, NSObject *super_) { return [UTType typeWithFilenameExtension:ext conformingToType:(UTType *)super_]; }
static inline NSObject *_Nullable pear_ut_mime(NSString *mime, NSObject *super_) { return [UTType typeWithMIMEType:mime conformingToType:(UTType *)super_]; }
static inline NSObject *_Nullable pear_ut_tag(NSString *tag, NSString *cls, NSObject *_Nullable super_) { return [UTType typeWithTag:tag tagClass:cls conformingToType:(UTType *_Nullable)super_]; }
static inline NSArray *pear_ut_tags(NSString *tag, NSString *cls, NSObject *_Nullable super_) { return [UTType typesWithTag:tag tagClass:cls conformingToType:(UTType *_Nullable)super_]; }
static inline NSObject *pear_ut_exported(NSString *identifier, NSObject *_Nullable parent) {
	return parent ? [UTType exportedTypeWithIdentifier:identifier conformingToType:(UTType *)parent] : [UTType exportedTypeWithIdentifier:identifier];
}
static inline NSObject *pear_ut_imported(NSString *identifier, NSObject *_Nullable parent) {
	return parent ? [UTType importedTypeWithIdentifier:identifier conformingToType:(UTType *)parent] : [UTType importedTypeWithIdentifier:identifier];
}

NS_ASSUME_NONNULL_END
