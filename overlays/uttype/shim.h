/* SPDX-License-Identifier: BSD-2-Clause */
/* The Objective-C messages libswiftUniformTypeIdentifiers sends to the class of UniformTypeIdentifiers.framework. */
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#include <dlfcn.h>

NS_ASSUME_NONNULL_BEGIN

/* The colour of a device's case, as the framework passes it. */
typedef struct {
	uint8_t type;		/* 1: an index, else red, green and blue */
	uint8_t pad[3];
	union {
		struct { uint8_t r, g, b; } rgb;
		int32_t index;
	} value;
} PearHardwareColor;

/* LaunchServices declares the class; only the type is needed here. */
@interface LSApplicationRecord : NSObject
@end

@interface UTType (PearPrivate)
+ (nullable UTType *)_typeWithDeviceModelCode:(NSString *)code enclosureColor:(PearHardwareColor)color;
+ (nullable UTType *)_typeWithIdentifier:(NSString *)identifier allowUndeclared:(BOOL)allow;
+ (nullable UTType *)_typeWithIdentifier:(NSString *)identifier constantIndex:(NSInteger)index error:(NSError **)error;
+ (nullable UTType *)_typeWithHFSTypeCode:(uint32_t)code conformingToType:(UTType *)supertype;
+ (nullable UTType *)_typeWithBluetoothProductID:(uint32_t)product vendorID:(uint16_t)vendor;
+ (UTType *)_exportedTypeWithIdentifier:(NSString *)identifier bundle:(NSBundle *)bundle conformingToType:(nullable UTType *)parent;
+ (UTType *)_importedTypeWithIdentifier:(NSString *)identifier bundle:(NSBundle *)bundle conformingToType:(nullable UTType *)parent;
+ (nullable UTType *)_typeOfItemAtFileURL:(NSURL *)url error:(NSError **)error;
+ (nullable UTType *)_typeOfPromiseAtFileURL:(NSURL *)url error:(NSError **)error;
+ (NSDictionary<NSString *, id> *)_typesWithIdentifiers:(NSSet<NSString *> *)identifiers;
+ (void)_enumerateAllDeclaredTypesUsingBlock:(void (NS_NOESCAPE ^)(id type, BOOL *stop))block;
@property (readonly) NSInteger _constantIndex;
@property (readonly) BOOL _isCoreType;
@property (readonly) BOOL _isExported;
@property (readonly) BOOL _isImported;
@property (readonly) BOOL _isWildcard;
/* id, so that Swift does not bridge these to the struct */
@property (readonly) NSSet *_childTypes;
@property (readonly) NSSet *_subtypes;
@property (readonly) NSArray *_parentTypes;
@property (readonly, nullable) NSString *_kindString;
- (nullable NSString *)_kindStringWithPreferredLocalizations:(NSArray<NSString *> *)localizations;
- (nullable NSString *)_localizedDescriptionWithPreferredLocalizations:(NSArray<NSString *> *)localizations;
@property (readonly) NSDictionary<NSString *, NSString *> *_kindStringDictionary;
@property (readonly) NSDictionary<NSString *, NSString *> *_localizedDescriptionDictionary;
@property (readonly, nullable) NSURL *referenceAccessoryURL;
- (BOOL)_getPreferredHFSTypeCode:(uint32_t *)code;
- (NSUInteger)_getHFSTypeCodes:(uint32_t *)codes count:(NSUInteger)count;
- (BOOL)_getEnclosureColor:(PearHardwareColor *)color NS_SWIFT_NAME(_get(enclosureColor:));
- (BOOL)_getPreferredEnclosureColor:(PearHardwareColor *)color;
- (NSUInteger)_getEnclosureColors:(PearHardwareColor *)colors count:(NSUInteger)count;
- (void)_setDefaultHandlerToApplicationRecord:(nullable LSApplicationRecord *)application
		completionHandler:(void (^)(BOOL done, NSError *_Nullable error))handler;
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
static inline NSObject *_Nullable pear_ut_allowing(NSString *identifier, bool allow) {
	return [UTType _typeWithIdentifier:identifier allowUndeclared:allow];
}
/* Coding is public, so it also works with a framework that lacks the two private methods it uses. */
static inline NSInteger pear_ut_constant_index(NSObject *type) {
	return [type respondsToSelector:@selector(_constantIndex)] ? ((UTType *)type)._constantIndex : -1;
}
static inline NSObject *_Nullable pear_ut_decoded(NSString *identifier, NSInteger index, NSError **error) {
	if ([UTType respondsToSelector:@selector(_typeWithIdentifier:constantIndex:error:)])
		return [UTType _typeWithIdentifier:identifier constantIndex:index error:error];
	UTType *type = [UTType typeWithIdentifier:identifier];
	if (type == nil && error != NULL)
		*error = [NSError errorWithDomain:NSCocoaErrorDomain code:4864
		    userInfo:@{NSDebugDescriptionErrorKey: @"Unrecognized type identifier."}];
	return type;
}
static inline NSObject *pear_ut_exported_from(NSString *identifier, NSBundle *bundle, NSObject *_Nullable parent) {
	return [UTType _exportedTypeWithIdentifier:identifier bundle:bundle conformingToType:(UTType *_Nullable)parent];
}
static inline NSObject *pear_ut_imported_from(NSString *identifier, NSBundle *bundle, NSObject *_Nullable parent) {
	return [UTType _importedTypeWithIdentifier:identifier bundle:bundle conformingToType:(UTType *_Nullable)parent];
}
static inline NSObject *_Nullable pear_ut_device(NSString *code, PearHardwareColor color) {
	return [UTType _typeWithDeviceModelCode:code enclosureColor:color];
}
static inline NSObject *_Nullable pear_ut_of_item(NSURL *url, NSError **error) { return [UTType _typeOfItemAtFileURL:url error:error]; }
static inline NSObject *_Nullable pear_ut_of_promise(NSURL *url, NSError **error) { return [UTType _typeOfPromiseAtFileURL:url error:error]; }
static inline NSObject *_Nullable pear_ut_hfs(uint32_t code, NSObject *super_) {
	return [UTType _typeWithHFSTypeCode:code conformingToType:(UTType *)super_];
}
static inline NSObject *_Nullable pear_ut_bluetooth(uint32_t product, uint16_t vendor) {
	return [UTType _typeWithBluetoothProductID:product vendorID:vendor];
}
static inline NSDictionary<NSString *, id> *pear_ut_types(NSSet<NSString *> *identifiers) {
	return [UTType _typesWithIdentifiers:identifiers];
}
static inline void pear_ut_enumerate(void (NS_NOESCAPE ^block)(id type, BOOL *stop)) {
	[UTType _enumerateAllDeclaredTypesUsingBlock:block];
}

/*
 * The framework's C functions for hardware colours, found when first asked for: a framework without them leaves the library
 * loadable and the colours absent.
 */
static inline bool pear_ut_current_color(PearHardwareColor *color) {
	bool (*get)(PearHardwareColor *) = (bool (*)(PearHardwareColor *))dlsym(RTLD_DEFAULT, "_UTHardwareColorGetCurrentEnclosureColor");
	return get != NULL && get(color);
}

NS_ASSUME_NONNULL_END
