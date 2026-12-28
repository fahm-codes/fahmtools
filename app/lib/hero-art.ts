export interface HeroArt {
	src: string;
	srcDark?: string;
	artist?: string;
	url?: string;
}

export const ART: HeroArt[] = [
	{
		src: '/heroes/fahm-1.jpg',
		artist: 'fahmtools',
	},
	{
		src: '/heroes/fahm-2.jpg',
		artist: 'fahmtools',
	},
];

/** file basename: fahm-1, fahm-2, ... */
export const heroArtId = (art: HeroArt): string =>
	art.src.replace(/^.*\//, '').replace(/\.\w+$/, '');

export const HERO_ART_IDS = ART.map(heroArtId);

export const isHalloween = (): boolean => false;

export const HERO_ART: HeroArt[] = ART;
