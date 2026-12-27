class_name QrCode
extends RefCounted
## Minimal QR encoder: version 3, error level L, byte mode, up to 53 characters.
## Enough for http://<address>:<port>/?k=<code>.

const N := 29
const DATA := 55
const EC := 15
const MAX_LENGTH := 53

static func texture(text: String) -> ImageTexture:
	var m := encode(text)
	var quiet := 2      # the card around it is white too
	var img := Image.create(N + quiet * 2, N + quiet * 2, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for y in N:
		for x in N:
			if m[y * N + x]:
				img.set_pixel(x + quiet, y + quiet, Color.BLACK)
	return ImageTexture.create_from_image(img)

## Row-major modules, 1 = dark.
static func encode(text: String) -> PackedByteArray:
	var words := _codewords(text.to_utf8_buffer())
	var m := PackedByteArray()
	m.resize(N * N)
	var used := PackedByteArray()
	used.resize(N * N)
	var put := func(x: int, y: int, dark: bool) -> void:
		m[y * N + x] = int(dark)
		used[y * N + x] = 1
	for c in [Vector2i(3, 3), Vector2i(N - 4, 3), Vector2i(3, N - 4)]:
		for dy in range(-4, 5):
			for dx in range(-4, 5):
				var x: int = c.x + dx
				var y: int = c.y + dy
				if x >= 0 and y >= 0 and x < N and y < N:
					var d := maxi(absi(dx), absi(dy))
					put.call(x, y, d != 2 and d != 4)
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			put.call(22 + dx, 22 + dy, maxi(absi(dx), absi(dy)) != 1)
	for i in range(8, N - 8):
		put.call(i, 6, i % 2 == 0)
		put.call(6, i, i % 2 == 0)
	# Format: level L (01), mask 0, protected by a BCH code.
	var fmt := 0b01000
	var rem := fmt
	for i in 10:
		rem = (rem << 1) ^ ((rem >> 9) * 0x537)
	var bits := ((fmt << 10) | rem) ^ 0x5412
	for i in 15:
		var dark := (bits >> i) & 1 == 1
		# Copy around the top-left finder.
		if i < 6:
			put.call(8, i, dark)
		elif i < 8:
			put.call(8, i + 1, dark)
		elif i == 8:
			put.call(7, 8, dark)
		else:
			put.call(14 - i, 8, dark)
		# Copy split between the other two.
		if i < 8:
			put.call(N - 1 - i, 8, dark)
		else:
			put.call(8, N - 15 + i, dark)
	put.call(8, N - 8, true)
	# Data runs in two-column stripes from the bottom right, up and down.
	var bit := 0
	var right := N - 1
	while right > 0:
		if right == 6:
			right = 5
		for step in N:
			var up := ((right + 1) & 2) == 0
			var y := N - 1 - step if up else step
			for k in 2:
				var x := right - k
				if used[y * N + x]:
					continue
				var dark := false
				if bit < words.size() * 8:
					dark = (words[bit >> 3] >> (7 - (bit & 7))) & 1 == 1
				bit += 1
				m[y * N + x] = int(dark != ((x + y) % 2 == 0))
		right -= 2
	return m

static func _codewords(bytes: PackedByteArray) -> PackedByteArray:
	assert(bytes.size() <= MAX_LENGTH)
	var bits: Array[int] = []
	var add := func(v: int, n: int) -> void:
		for i in range(n - 1, -1, -1):
			bits.append((v >> i) & 1)
	add.call(0b0100, 4)
	add.call(bytes.size(), 8)
	for b in bytes:
		add.call(b, 8)
	add.call(0, mini(4, DATA * 8 - bits.size()))
	while bits.size() % 8:
		bits.append(0)
	var out := PackedByteArray()
	for i in range(0, bits.size(), 8):
		var v := 0
		for j in 8:
			v = v << 1 | bits[i + j]
		out.append(v)
	var pad := 0xEC
	while out.size() < DATA:
		out.append(pad)
		pad ^= 0xEC ^ 0x11
	# Reed-Solomon over GF(256).
	var gen := PackedByteArray()
	gen.resize(EC)
	gen[EC - 1] = 1
	var root := 1
	for i in EC:
		for j in EC:
			gen[j] = _mul(gen[j], root)
			if j + 1 < EC:
				gen[j] ^= gen[j + 1]
		root = _mul(root, 2)
	var rem := PackedByteArray()
	rem.resize(EC)
	for b in out:
		var f := b ^ rem[0]
		for j in EC - 1:
			rem[j] = rem[j + 1]
		rem[EC - 1] = 0
		for j in EC:
			rem[j] ^= _mul(gen[j], f)
	out.append_array(rem)
	return out

static func _mul(x: int, y: int) -> int:
	var z := 0
	for i in range(7, -1, -1):
		z = (z << 1) ^ ((z >> 7) * 0x11D)
		z ^= ((y >> i) & 1) * x
	return z & 0xFF
