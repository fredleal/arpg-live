class_name SoundEvents
extends RefCounted
## Which sound each event of the simulation has (`FightSounds`).

const KIND_OF: Dictionary[SimEvent.Kind, SoundMaker.Kind] = {
	SimEvent.Kind.HIT: SoundMaker.Kind.HIT,
	SimEvent.Kind.PREPARE: SoundMaker.Kind.PREPARE,
	SimEvent.Kind.DEATH: SoundMaker.Kind.DEATH,
	SimEvent.Kind.HEAL: SoundMaker.Kind.HEAL,
	SimEvent.Kind.HEAVY_RAISE: SoundMaker.Kind.HEAVY_RAISE,
	SimEvent.Kind.HEAVY_READY: SoundMaker.Kind.HEAVY_READY,
	SimEvent.Kind.SNARE: SoundMaker.Kind.SNARE,
	SimEvent.Kind.VOLLEY: SoundMaker.Kind.VOLLEY,
	SimEvent.Kind.LEAP: SoundMaker.Kind.LEAP,
	SimEvent.Kind.RAIN: SoundMaker.Kind.RAIN,
}
