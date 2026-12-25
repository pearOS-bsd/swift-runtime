// SPDX-License-Identifier: BSD-2-Clause
// The identifiers of the declared constants, in the order Apple's library lists them (read from it on macOS 26).

extension UTType {
	// a type this system does not declare is left out
	private static func named(_ identifiers: [String]) -> [UTType] {
		identifiers.compactMap { UTType($0) }
	}

	public static var _namedConstants_UTCoreTypes: [UTType] {
		named([
			"public.item", "public.content", "public.composite-content", "public.disk-image", "public.data", "public.directory",
			"com.apple.resolvable", "public.symlink", "public.executable", "com.apple.mount-point", "com.apple.alias-file",
			"com.apple.bookmark", "public.url", "public.file-url", "public.text", "public.plain-text", "public.utf8-plain-text",
			"public.utf16-external-plain-text", "public.utf16-plain-text", "public.delimited-values-text",
			"public.comma-separated-values-text", "public.tab-separated-values-text", "public.utf8-tab-separated-values-text",
			"public.rtf", "public.html", "public.xml", "public.yaml", "public.source-code", "public.assembly-source",
			"public.c-source", "public.objective-c-source", "public.swift-source", "public.c-plus-plus-source",
			"public.objective-c-plus-plus-source", "public.c-header", "public.c-plus-plus-header", "public.script",
			"com.apple.applescript.text", "com.apple.applescript.script", "com.apple.applescript.script-bundle",
			"com.netscape.javascript-source", "public.shell-script", "public.perl-script", "public.python-script",
			"public.ruby-script", "public.php-script", "public.json", "com.apple.property-list", "com.apple.xml-property-list",
			"com.apple.binary-property-list", "com.adobe.pdf", "com.apple.rtfd", "com.apple.flat-rtfd", "com.apple.webarchive",
			"public.image", "public.jpeg", "public.tiff", "com.compuserve.gif", "public.png", "com.apple.icns",
			"com.microsoft.bmp", "com.microsoft.ico", "public.camera-raw-image", "public.svg-image", "com.apple.live-photo",
			"public.heif", "public.heic", "org.webmproject.webp", "public.3d-content", "com.pixar.universal-scene-description",
			"com.pixar.universal-scene-description-mobile", "com.apple.reality", "com.apple.scenekit.scene", "com.apple.arobject",
			"public.audiovisual-content", "public.movie", "public.video", "public.audio", "com.apple.quicktime-movie",
			"public.mpeg", "public.mpeg-2-video", "public.mpeg-2-transport-stream", "public.mp3", "public.mpeg-4",
			"public.mpeg-4-audio", "com.apple.protected-mpeg-4-audio", "com.apple.protected-mpeg-4-video", "public.avi",
			"public.aiff-audio", "com.microsoft.waveform-audio", "public.midi-audio", "public.playlist", "public.m3u-playlist",
			"public.folder", "public.volume", "com.apple.package", "com.apple.bundle", "com.apple.plugin",
			"com.apple.metadata-importer", "com.apple.quicklook-generator", "com.apple.xpc-service", "com.apple.framework",
			"com.apple.application", "com.apple.application-bundle", "com.apple.application-and-system-extension",
			"public.unix-executable", "com.microsoft.windows-executable", "com.apple.systempreference.prefpane", "public.archive",
			"org.gnu.gnu-zip-archive", "public.bzip2-archive", "public.zip-archive", "com.apple.archive", "public.spreadsheet",
			"public.presentation", "public.database", "public.message", "public.contact", "public.vcard", "public.to-do-item",
			"public.calendar-event", "public.email-message", "com.apple.internet-location", "com.microsoft.internet-shortcut",
			"public.font", "public.bookmark", "com.rsa.pkcs-12", "public.x509-certificate", "org.idpf.epub-container",
			"public.log", "public.make-source", "public.css", "public.heics", "com.ilm.openexr-image", "com.adobe.raw-image",
			"public.tar-archive", "public.geojson", "com.apple.linkpresentation.metadata", "public.jpeg-xl",
			"com.apple.haptics.ahap",
		])
	}

	public static var _namedConstants_UTCoreTypesPriv: [UTType] {
		named([
			"public.block-special", "public.character-special", "public.named-pipe", "public.socket", "public.device",
			"public.computer", "public.generic-pc", "public.speaker", "public.display", "com.apple.device", "com.apple.mac",
			"com.apple.imac", "com.apple.macpro", "com.apple.macmini", "com.apple.mac.laptop", "com.apple.macbook",
			"com.apple.macbookair", "com.apple.macbookpro", "com.apple.ios-device", "com.apple.iphone", "com.apple.ipad",
			"com.apple.ipod", "com.apple.ios-simulator", "com.apple.watch", "com.apple.apple-tv", "com.apple.homepod",
			"com.apple.pkpass", "com.apple.pkpass-data", "public.heif-standard", "com.apple.drop-folder",
			"com.apple.applications-folder", "com.apple.library-folder", "com.apple.servers-folder",
			"com.apple.network-neighborhood", "com.apple.data-container", "public.app-category", "public.app-category.business",
			"public.app-category.developer-tools", "public.app-category.education", "public.app-category.entertainment",
			"public.app-category.finance", "public.app-category.games", "public.app-category.action-games",
			"public.app-category.adventure-games", "public.app-category.arcade-games", "public.app-category.board-games",
			"public.app-category.card-games", "public.app-category.casino-games", "public.app-category.dice-games",
			"public.app-category.educational-games", "public.app-category.family-games", "public.app-category.kids-games",
			"public.app-category.music-games", "public.app-category.puzzle-games", "public.app-category.racing-games",
			"public.app-category.role-playing-games", "public.app-category.simulation-games", "public.app-category.sports-games",
			"public.app-category.strategy-games", "public.app-category.trivia-games", "public.app-category.word-games",
			"public.app-category.graphics-design", "public.app-category.healthcare-fitness", "public.app-category.lifestyle",
			"public.app-category.medical", "public.app-category.music", "public.app-category.news",
			"public.app-category.photography", "public.app-category.productivity", "public.app-category.reference",
			"public.app-category.social-networking", "public.app-category.sports", "public.app-category.travel",
			"public.app-category.utilities", "public.app-category.video", "public.app-category.weather",
			"public.app-category.bookmarks", "public.app-category.books", "public.app-category.navigation",
			"public.app-category.photography-and-video", "public.app-category.food-and-drink", "public.app-category.shopping",
			"public.app-category.magazines-and-newspapers", "com.apple.remote-application-placeholder", "com.apple.pkpasses-data",
			"com.apple.encrypted-archive", "com.apple.visionpro", "com.apple.mxi.file",
		])
	}
}
