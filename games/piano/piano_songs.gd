class_name PianoSongs
## Songs to follow, as semitones above C4. Children play at their own pace, so
## there is no rhythm. All of these melodies are in the public domain.

const TWINKLE: Array[int] = [
	0, 0, 7, 7, 9, 9, 7, 5, 5, 4, 4, 2, 2, 0,
	7, 7, 5, 5, 4, 4, 2, 7, 7, 5, 5, 4, 4, 2,
	0, 0, 7, 7, 9, 9, 7, 5, 5, 4, 4, 2, 2, 0,
]
## Happy Birthday in F, which needs one black key.
const BIRTHDAY: Array[int] = [
	0, 0, 2, 0, 5, 4, 0, 0, 2, 0, 7, 5,
	0, 0, 12, 9, 5, 4, 2, 10, 10, 9, 5, 7, 5,
]
const JINGLE_BELLS: Array[int] = [
	4, 4, 4, 4, 4, 4, 4, 7, 0, 2, 4,
	5, 5, 5, 5, 5, 4, 4, 4, 4, 2, 2, 4, 2, 7,
	4, 4, 4, 4, 4, 4, 4, 7, 0, 2, 4,
	5, 5, 5, 5, 5, 4, 4, 4, 7, 7, 5, 2, 0,
]

const ALL: Array[Array] = [TWINKLE, BIRTHDAY, JINGLE_BELLS]
