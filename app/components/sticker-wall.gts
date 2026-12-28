import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { fn } from '@ember/helper';
import './sticker-wall.css';

interface Sticker {
	id: string;
	label: string;
	sub: string;
	bg: string;
	fg: string;
	accent: string;
	rot: string;
}

const WALL_STICKERS: Sticker[] = [
	{ id: 'free', label: 'no login, no fee, fahmtools stays free', sub: 'FOREVER LOCAL', bg: '#1b5288', fg: '#f8fbff', accent: '#f5c04e', rot: '-3deg' },
	{ id: 'privacy', label: 'privacy policy: no data collected', sub: 'ZERO TRACKING', bg: '#f8fbff', fg: '#0f2035', accent: '#1b5288', rot: '2.5deg' },
	{ id: 'local', label: '100% browser processed', sub: 'FAHMTOOLS', bg: '#b34321', fg: '#fffbf4', accent: '#f5c04e', rot: '-2deg' },
	{ id: 'craft', label: 'small tools for curious hands', sub: 'BUILT BY FAHM-CODES', bg: '#1e6626', fg: '#faf5e6', accent: '#c2ad61', rot: '3deg' },
	{ id: 'offline', label: 'offline-ready indie toolkit', sub: 'NO SERVERS', bg: '#272722', fg: '#fafaf8', accent: '#72b6ec', rot: '-3.5deg' },
];

function downloadStickerCanvas(title: string, sub: string, bg: string, fg: string, accent: string, filename: string) {
	const canvas = document.createElement('canvas');
	const s = 3;
	canvas.width = 480 * s;
	canvas.height = 200 * s;
	const ctx = canvas.getContext('2d');
	if (!ctx) return;
	ctx.scale(s, s);
	ctx.fillStyle = '#fffdf7';
	ctx.fillRect(14, 14, 452, 172);
	ctx.fillStyle = bg;
	ctx.fillRect(28, 28, 424, 144);
	ctx.strokeStyle = accent;
	ctx.lineWidth = 3;
	ctx.strokeRect(36, 36, 408, 128);
	ctx.fillStyle = fg;
	ctx.textAlign = 'center';
	ctx.textBaseline = 'middle';
	ctx.font = 'italic 700 26px "Open Sans", sans-serif';
	ctx.fillText(title, 240, 92, 380);
	ctx.fillStyle = accent;
	ctx.font = '700 13px monospace';
	ctx.fillText(sub, 240, 134);
	canvas.toBlob((blob) => {
		if (!blob) return;
		const url = URL.createObjectURL(blob);
		const a = document.createElement('a');
		a.href = url;
		a.download = filename;
		a.click();
		setTimeout(() => URL.revokeObjectURL(url), 1000);
	}, 'image/png');
}

export interface StickerWallSignature {
	Element: HTMLElement;
}

export class StickerWall extends Component<StickerWallSignature> {
	downloadSticker = (sticker: Sticker) => {
		downloadStickerCanvas(
			sticker.label,
			sticker.sub,
			sticker.bg,
			sticker.fg,
			sticker.accent,
			`fahmtools-${sticker.id}.png`,
		);
	};

	<template>
		<section class="dt-sticker-wall" ...attributes>
			<div style="text-align:center;margin-bottom:20px;">
				<h2 style="margin:0 0 4px;font-style:italic;font-weight:700;">Stickers</h2>
				<p style="margin:0;opacity:0.75;">Free for the taking. Click one to download a print-ready PNG!</p>
			</div>
			<div style="display:flex;flex-wrap:wrap;gap:22px;justify-content:center;align-items:center;">
				{{#each WALL_STICKERS as |sticker|}}
					<button
						type="button"
						style="cursor:pointer;border:6px solid #fffdf7;padding:14px 18px;width:210px;background:{{sticker.bg}};color:{{sticker.fg}};outline:2px solid {{sticker.accent}};outline-offset:-8px;transform:rotate({{sticker.rot}});box-shadow:0 6px 16px rgba(0,0,0,0.2);font-family:inherit;"
						title="Download {{sticker.label}}"
						{{on "click" (fn this.downloadSticker sticker)}}
					>
						<div style="font-style:italic;font-weight:700;font-size:15px;line-height:1.15;">{{sticker.label}}</div>
						<div style="margin-top:6px;font-family:monospace;font-size:10px;letter-spacing:0.08em;color:{{sticker.accent}};">{{sticker.sub}}</div>
					</button>
				{{/each}}
			</div>
		</section>
	</template>
}

export interface PeelStickerSignature {
	Element: HTMLDivElement;
	Args: {
		tool: string;
		label: string;
	};
}

export class PeelSticker extends Component<PeelStickerSignature> {
	download = () => {
		downloadStickerCanvas(
			this.args.label || this.args.tool,
			'FAHMTOOLS · LOCAL',
			'#1b5288',
			'#f8fbff',
			'#f5c04e',
			`fahmtools-${this.args.tool}.png`,
		);
	};

	<template>
		<div style="display:flex;flex-direction:column;align-items:center;padding:14px;gap:6px;" ...attributes>
			<button
				type="button"
				style="cursor:pointer;border:5px solid #fffdf7;padding:10px 16px;background:var(--canon-primary,#1b5288);color:var(--canon-primary-foreground,#f8fbff);box-shadow:0 4px 12px rgba(0,0,0,0.18);transform:rotate(-1.5deg);font-style:italic;font-weight:700;font-size:14px;font-family:inherit;"
				title="Download {{@label}} sticker"
				{{on "click" this.download}}
			>
				<div>{{@label}}</div>
				<div style="font-family:monospace;font-size:9px;letter-spacing:0.08em;opacity:0.85;margin-top:2px;">FAHMTOOLS · LOCAL</div>
			</button>
			<span style="font-size:12px;opacity:0.65;">Have a sticker! Click to download.</span>
		</div>
	</template>
}

export default StickerWall;
