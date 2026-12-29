extends RefCounted
## Official 150J Hawk palette: 12 plumage colors, 12 colorblind feather marks,
## and the fixed brand colors shared by every hawk (white chest and cheek, golden
## beak, eyes and talons, royal blue and gold 150J shield).
## Source of truth: assets/hawk/reference/hawkdoku_approved_reference.png

const ORDER: Array = [
	"royal_blue", "crimson_red", "black", "white", "silver", "orange",
	"green", "yellow", "purple", "brown", "teal", "pink",
]

## main / dark / light: crest and tail feathers.
## wing / wing_dark / wing_light: wing feathers. The official Royal Blue hawk
## keeps the approved two-tone look: crimson crest and tail, royal blue wings.
const COLORS: Dictionary = {
	"royal_blue": {
		"name": "Royal Blue", "main": "C8202F", "dark": "8A1220", "light": "E8474F",
		"wing": "2A5FD6", "wing_dark": "163B99", "wing_light": "5B87EC",
		"mark": "circle", "ink": "FFFFFF", "accent": "2A5FD6",
		"note": "Official 150J colourway: crimson crest and tail, royal blue wings.",
	},
	"crimson_red": {
		"name": "Crimson Red", "main": "C8202F", "dark": "8A1220", "light": "E8474F",
		"wing": "D62B3A", "wing_dark": "961826", "wing_light": "F05A62",
		"mark": "triangle", "ink": "FFFFFF", "accent": "C8202F",
		"note": "Crimson plumage with deeper crimson wings.",
	},
	"black": {
		"name": "Black", "main": "23262B", "dark": "101216", "light": "4A505C",
		"wing": "33373F", "wing_dark": "15171C", "wing_light": "5E6675",
		"mark": "diamond", "ink": "F5C518", "accent": "33373F",
		"note": "Charcoal black plumage with gold ink on the badge.",
	},
	"white": {
		"name": "White", "main": "F2F4F7", "dark": "C3CCD8", "light": "FFFFFF",
		"wing": "EEF1F6", "wing_dark": "BCC6D4", "wing_light": "FFFFFF",
		"mark": "square", "ink": "1B1F24", "accent": "D5DCE6",
		"note": "Bright white plumage with cool grey shadows and dark ink badge.",
	},
	"silver": {
		"name": "Silver", "main": "A9B2BD", "dark": "6F7A87", "light": "DCE2EA",
		"wing": "8E99A6", "wing_dark": "5D6773", "wing_light": "C6CED8",
		"mark": "ring", "ink": "1B1F24", "accent": "8E99A6",
		"note": "Steel silver plumage, clearly darker and cooler than White, with a ring badge.",
	},
	"orange": {
		"name": "Orange", "main": "F07818", "dark": "A94E0A", "light": "FF9A45",
		"wing": "F07818", "wing_dark": "A94E0A", "wing_light": "FFA45A",
		"mark": "chevron", "ink": "1B1F24", "accent": "F07818",
		"note": "Bright orange plumage.",
	},
	"green": {
		"name": "Green", "main": "2E9E4F", "dark": "1B6B34", "light": "5CCB7D",
		"wing": "2E9E4F", "wing_dark": "1B6B34", "wing_light": "66D489",
		"mark": "cross", "ink": "FFFFFF", "accent": "2E9E4F",
		"note": "Leaf green plumage.",
	},
	"yellow": {
		"name": "Yellow", "main": "F5C518", "dark": "B38A07", "light": "FFE466",
		"wing": "F5C518", "wing_dark": "B38A07", "wing_light": "FFEA7A",
		"mark": "star", "ink": "1B1F24", "accent": "F5C518",
		"note": "Golden yellow plumage.",
	},
	"purple": {
		"name": "Purple", "main": "7A3FB8", "dark": "4E247C", "light": "A66EE0",
		"wing": "7A3FB8", "wing_dark": "4E247C", "wing_light": "B27DEB",
		"mark": "crescent", "ink": "FFFFFF", "accent": "7A3FB8",
		"note": "Royal purple plumage.",
	},
	"brown": {
		"name": "Brown", "main": "7B4A2B", "dark": "4F2C16", "light": "A8704B",
		"wing": "7B4A2B", "wing_dark": "4F2C16", "wing_light": "B37A54",
		"mark": "bars1", "ink": "FFFFFF", "accent": "7B4A2B",
		"note": "Earth brown plumage.",
	},
	"teal": {
		"name": "Teal", "main": "12938E", "dark": "0A5F5C", "light": "3FC4BE",
		"wing": "12938E", "wing_dark": "0A5F5C", "wing_light": "4DD1CB",
		"mark": "bars2", "ink": "FFFFFF", "accent": "12938E",
		"note": "Ocean teal plumage.",
	},
	"pink": {
		"name": "Pink", "main": "E85D9E", "dark": "9E3064", "light": "FF8FC2",
		"wing": "E85D9E", "wing_dark": "9E3064", "wing_light": "FFA2CE",
		"mark": "dots", "ink": "1B1F24", "accent": "E85D9E",
		"note": "Bubblegum pink plumage.",
	},
}

const EXPRESSIONS: Array = ["neutral", "happy", "angry", "celebrating"]

# Fixed brand colors (same on every hawk).
const OUTLINE := Color("141826")
const HALO := Color("FFFFFF")
const WHITE_FEATHER := Color("F7F8FA")
const WHITE_SHADOW := Color("D2DAE5")
const WHITE_SHINE := Color("FFFFFF")
const GOLD := Color("F5C518")
const GOLD_DARK := Color("C4860A")
const GOLD_LIGHT := Color("FFE46B")
const BEAK_YELLOW := Color("FFD23A")
const BEAK_ORANGE := Color("F09A1C")
const BEAK_TIP := Color("4A4F5C")
const BEAK_TIP_DARK := Color("2A2D36")
const EYE_IRIS := Color("FFB21C")
const EYE_IRIS_DARK := Color("C97800")
const EYE_IRIS_LIGHT := Color("FFE066")
const EYE_PUPIL := Color("17181F")
const MOUTH_DARK := Color("5E101B")
const TONGUE := Color("E2506A")
const SHIELD_BLUE := Color("1E42A6")
const SHIELD_BLUE_LIGHT := Color("2F5AD0")
const SHIELD_BLUE_DARK := Color("12296C")
const ANGER := Color("E3262E")


static func color_of(idx: int) -> Dictionary:
	return COLORS[ORDER[posmod(idx, ORDER.size())]]


static func color_idx_of(id: String) -> int:
	return maxi(0, ORDER.find(id))


static func hex(s: String) -> Color:
	return Color(s)
