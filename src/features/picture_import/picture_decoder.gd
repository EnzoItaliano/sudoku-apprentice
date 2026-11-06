class_name PictureDecoder
extends RefCounted
## Decodes picture bytes (PNG, JPEG or WebP, recognised by content) into an [Image] and
## applies a JPEG's EXIF orientation, so a phone photo taken sideways comes out upright.
##
## Pure functions; safe to call from a worker thread. Reads nothing outside the bytes
## it is given. A truncated or malformed file gives [code]null[/code] (or orientation 1
## for EXIF), never an out-of-range read.
##
## Example:
## [codeblock]
## var image: Image = PictureDecoder.decode(FileAccess.get_file_as_bytes(path))
## if image == null:
##     print("not a readable picture")
## [/codeblock]

## Fewest bytes a picture file can have and still be tried.
const MIN_BYTES: int = 12
## Smallest accepted picture edge, in pixels.
const MIN_SIDE: int = 32
## Largest accepted picture, in pixels (width times height). Checked against the file's
## header before decoding, so a larger file never takes the memory to decode it.
const MAX_PIXELS: int = 120_000_000
## Bytes a PNG file needs to reach the end of its stated size.
const PNG_HEADER_BYTES: int = 24
## Bytes a WebP file needs to reach the end of its stated size, in any of its three forms.
const WEBP_HEADER_BYTES: int = 30
## EXIF tag that holds the orientation.
const EXIF_TAG_ORIENTATION: int = 0x0112
## Longest run of EXIF entries that is read; a real file has a few dozen.
const EXIF_MAX_ENTRIES: int = 512
## Bytes in one EXIF directory entry.
const EXIF_ENTRY_BYTES: int = 12


## Decodes [param bytes]. Returns the upright picture, or null when the bytes are not a
## readable PNG, JPEG or WebP, the header states no size or more than
## [constant MAX_PIXELS], or the picture is smaller than [constant MIN_SIDE].
static func decode(bytes: PackedByteArray) -> Image:
	if bytes.size() < MIN_BYTES:
		return null
	var declared: Vector2i = declared_size(bytes)
	if declared.x <= 0 or declared.y <= 0 or declared.x * declared.y > MAX_PIXELS:
		return null
	var image := Image.new()
	var err: Error = ERR_FILE_UNRECOGNIZED
	var orientation: int = 1
	if bytes[0] == 0x89 and bytes[1] == 0x50:
		err = image.load_png_from_buffer(bytes)
	elif bytes[0] == 0xFF and bytes[1] == 0xD8:
		err = image.load_jpg_from_buffer(bytes)
		if err == OK:
			orientation = exif_orientation(bytes)
	elif bytes.slice(0, 4).get_string_from_ascii() == "RIFF":
		err = image.load_webp_from_buffer(bytes)
	if err != OK or image.is_empty():
		return null
	if image.get_width() < MIN_SIDE or image.get_height() < MIN_SIDE \
			or image.get_width() * image.get_height() > MAX_PIXELS:
		return null
	match orientation:
		3:
			image.rotate_180()
		6:
			image.rotate_90(CLOCKWISE)
		8:
			image.rotate_90(COUNTERCLOCKWISE)
	return image


## The picture size a PNG, JPEG or WebP file states in its header, read without decoding.
## [constant Vector2i.ZERO] when the format is not recognised or the header is truncated
## or malformed. Every read is range-checked.
static func declared_size(bytes: PackedByteArray) -> Vector2i:
	if bytes.size() < MIN_BYTES:
		return Vector2i.ZERO
	if bytes[0] == 0x89 and bytes[1] == 0x50:
		return _png_size(bytes)
	if bytes[0] == 0xFF and bytes[1] == 0xD8:
		return _jpeg_size(bytes)
	if bytes.slice(0, 4).get_string_from_ascii() == "RIFF":
		return _webp_size(bytes)
	return Vector2i.ZERO


## The EXIF orientation of a JPEG (1 to 8), or 1 when the file has none or its EXIF
## block is truncated or malformed. Every read is range-checked.
static func exif_orientation(bytes: PackedByteArray) -> int:
	var size: int = bytes.size()
	var pos: int = 2
	while pos + 4 <= size and bytes[pos] == 0xFF:
		var marker: int = bytes[pos + 1]
		if marker == 0xDA or marker == 0xD9:
			break  # image data starts; no EXIF after this
		if marker == 0x01 or (marker >= 0xD0 and marker <= 0xD8):
			pos += 2  # markers without a length
			continue
		var length: int = _u16(bytes, pos + 2, false)
		if length < 2:
			return 1
		if marker == 0xE1 and pos + 10 <= size \
				and bytes.slice(pos + 4, pos + 8).get_string_from_ascii() == "Exif":
			return _orientation_in_tiff(bytes, pos + 10)
		pos += 2 + length
	return 1


# Reads the orientation tag of the TIFF block that starts at [param tiff].
static func _orientation_in_tiff(bytes: PackedByteArray, tiff: int) -> int:
	if tiff + 8 > bytes.size():
		return 1
	var little: bool = bytes[tiff] == 0x49
	if not little and bytes[tiff] != 0x4D:
		return 1
	var ifd: int = tiff + _u32(bytes, tiff + 4, little)
	if ifd < tiff or ifd + 2 > bytes.size():
		return 1
	var count: int = mini(_u16(bytes, ifd, little), EXIF_MAX_ENTRIES)
	for i: int in count:
		var entry: int = ifd + 2 + EXIF_ENTRY_BYTES * i
		if entry + EXIF_ENTRY_BYTES > bytes.size():
			return 1
		if _u16(bytes, entry, little) == EXIF_TAG_ORIENTATION:
			var value: int = _u16(bytes, entry + 8, little)
			return value if value >= 1 and value <= 8 else 1
	return 1


# The first chunk of a PNG is IHDR: big-endian width and height.
static func _png_size(bytes: PackedByteArray) -> Vector2i:
	if bytes.size() < PNG_HEADER_BYTES or bytes.slice(12, 16).get_string_from_ascii() != "IHDR":
		return Vector2i.ZERO
	return Vector2i(_u32(bytes, 16, false), _u32(bytes, 20, false))


# Walks the JPEG markers to the first start-of-frame. An EXIF thumbnail sits inside its
# APP1 segment, which is skipped whole, so this is the main picture's size.
static func _jpeg_size(bytes: PackedByteArray) -> Vector2i:
	var size: int = bytes.size()
	var pos: int = 2
	while pos + 4 <= size and bytes[pos] == 0xFF:
		var marker: int = bytes[pos + 1]
		if marker == 0xFF:
			pos += 1  # fill byte before a marker
			continue
		if marker == 0xDA or marker == 0xD9:
			return Vector2i.ZERO  # image data with no frame header before it
		if marker == 0x01 or (marker >= 0xD0 and marker <= 0xD8):
			pos += 2  # markers without a length
			continue
		# C4 (Huffman), C8 (reserved) and CC (arithmetic) share the range of the frame markers.
		if marker >= 0xC0 and marker <= 0xCF and marker != 0xC4 and marker != 0xC8 and marker != 0xCC:
			if pos + 9 > size:
				return Vector2i.ZERO
			return Vector2i(_u16(bytes, pos + 7, false), _u16(bytes, pos + 5, false))
		var length: int = _u16(bytes, pos + 2, false)
		if length < 2:
			return Vector2i.ZERO
		pos += 2 + length
	return Vector2i.ZERO


# A WebP's first chunk is VP8 (lossy), VP8L (lossless) or VP8X (extended, with a canvas size).
static func _webp_size(bytes: PackedByteArray) -> Vector2i:
	if bytes.size() < WEBP_HEADER_BYTES or bytes.slice(8, 12).get_string_from_ascii() != "WEBP":
		return Vector2i.ZERO
	match bytes.slice(12, 16).get_string_from_ascii():
		"VP8 ":
			if bytes[23] != 0x9D or bytes[24] != 0x01 or bytes[25] != 0x2A:
				return Vector2i.ZERO
			return Vector2i(_u16(bytes, 26, true) & 0x3FFF, _u16(bytes, 28, true) & 0x3FFF)
		"VP8L":
			if bytes[20] != 0x2F:
				return Vector2i.ZERO
			var packed: int = _u32(bytes, 21, true)
			return Vector2i((packed & 0x3FFF) + 1, ((packed >> 14) & 0x3FFF) + 1)
		"VP8X":
			return Vector2i(_u24_little(bytes, 24) + 1, _u24_little(bytes, 27) + 1)
	return Vector2i.ZERO


# Callers have checked that [param pos] + 2 is within [param bytes].
static func _u16(bytes: PackedByteArray, pos: int, little: bool) -> int:
	if pos + 2 > bytes.size():
		return 0
	return (bytes[pos] | bytes[pos + 1] << 8) if little else (bytes[pos] << 8 | bytes[pos + 1])


static func _u24_little(bytes: PackedByteArray, pos: int) -> int:
	return bytes[pos] | bytes[pos + 1] << 8 | bytes[pos + 2] << 16


static func _u32(bytes: PackedByteArray, pos: int, little: bool) -> int:
	if little:
		return _u16(bytes, pos, true) | _u16(bytes, pos + 2, true) << 16
	return _u16(bytes, pos, false) << 16 | _u16(bytes, pos + 2, false)
