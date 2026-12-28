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
	{ id: 'free', label: 'NO LOGIN, NO FEE, FAHMTOOLS STAYS FREE', sub: 'FOREVER LOCAL', bg: '#fffdf7', fg: '#1b5e35', accent: '#1b5e35', rot: '-2.5deg' },
	{ id: 'privacy', label: 'PRIVACY POLICY: ZERO DATA EVER LEAVES', sub: 'ON-DEVICE ONLY', bg: '#fffdf7', fg: '#1a2230', accent: '#1a2230', rot: '2deg' },
	{ id: 'local', label: '100% BROWSER PROCESSED TOOLKIT', sub: 'FAHMTOOLS', bg: '#fffdf7', fg: '#b34321', accent: '#b34321', rot: '-1.8deg' },
	{ id: 'craft', label: 'POCKET SWISS-ARMY KIT FOR BUILDERS', sub: 'BY FAHM-CODES', bg: '#fffdf7', fg: '#1b5e35', accent: '#1b5e35', rot: '2.5deg' },
	{ id: 'offline', label: 'OFFLINE-READY INDIE TOOLKIT', sub: 'NO SERVERS', bg: '#fffdf7', fg: '#1b5288', accent: '#1b5288', rot: '-3deg' },
];

const ART_URL = '/stickers/fahm-mascot-ink.svg';

function loadArt(): Promise<HTMLImageElement | null> {
	return new Promise((resolve) => {
		const img = new Image();
		img.crossOrigin = 'anonymous';
		img.onload = () => resolve(img);
		img.onerror = () => resolve(null);
		img.src = ART_URL;
	});
}

function wrapLines(ctx: CanvasRenderingContext2D, text: string, maxWidth: number): string[] {
	const words = text.split(/\s+/);
	const lines: string[] = [];
	let current = '';
	for (const word of words) {
		const test = current ? `${current} ${word}` : word;
		if (ctx.measureText(test).width > maxWidth && current) {
			lines.push(current);
			current = word;
		} else {
			current = test;
		}
	}
	if (current) lines.push(current);
	return lines;
}

async function downloadStickerCanvas(title: string, sub: string, bg: string, fg: string, accent: string, filename: string) {
	const canvas = document.createElement('canvas');
	const s = 3;
	const W = 540;
	const H = 176;
	canvas.width = W * s;
	canvas.height = H * s;
	const ctx = canvas.getContext('2d');
	if (!ctx) return;
	ctx.scale(s, s);

	// Paper vinyl die-cut margin
	ctx.fillStyle = bg;
	ctx.fillRect(0, 0, W, H);

	// Crisp ink frame
	ctx.strokeStyle = accent;
	ctx.lineWidth = 5;
	ctx.strokeRect(12, 12, W - 24, H - 24);

	// Divider between mascot and text
	ctx.beginPath();
	ctx.moveTo(156, 12);
	ctx.lineTo(156, H - 12);
	ctx.lineWidth = 3.5;
	ctx.stroke();

	// Custom hand-drawn SVG mascot
	const art = await loadArt();
	if (art) {
		ctx.drawImage(art, 22, 22, 126, 126);
	}

	// Ensure handwritten font is ready before drawing PNG
	await document.fonts?.ready;

	// Copy block
	const textX = 178;
	const maxTextW = W - textX - 28;
	ctx.fillStyle = fg;
	ctx.textAlign = 'left';
	ctx.textBaseline = 'top';
	ctx.font = '700 28px "Patrick Hand", cursive';
	const lines = wrapLines(ctx, title.toUpperCase(), maxTextW).slice(0, 3);
	const lineH = 30;
	const totalH = lines.length * lineH + 28;
	let y = (H - totalH) / 2;
	for (const line of lines) {
		ctx.fillText(line, textX, y, maxTextW);
		y += lineH;
	}

	// Clean inverted ink pill
	ctx.font = '700 14px "Patrick Hand", cursive';
	const tagW = Math.min(ctx.measureText(sub).width + 18, maxTextW);
	ctx.fillStyle = accent;
	ctx.fillRect(textX, y + 7, tagW, 21);
	ctx.fillStyle = bg;
	ctx.textBaseline = 'middle';
	ctx.fillText(sub, textX + 9, y + 17.5, maxTextW - 18);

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
		void downloadStickerCanvas(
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
			<div style="display:flex;flex-wrap:wrap;gap:24px;justify-content:center;align-items:center;">
				{{#each WALL_STICKERS as |sticker|}}
					<button
						type="button"
						class="dt-sticker-btn"
						style="cursor:pointer;"
						title="Download {{sticker.label}}"
						{{on "click" (fn this.downloadSticker sticker)}}
					>
						<span
							class="dt-sticker-lift"
							style="--dt-sticker-rot:{{sticker.rot}};display:flex;align-items:stretch;width:300px;background:#fffdf7;color:{{sticker.fg}};border:3px solid {{sticker.accent}};box-shadow:0 0 0 6px #fffdf7,0 6px 16px rgba(0,0,0,0.14);text-align:left;"
						>
							<span style="display:flex;align-items:center;justify-content:center;padding:6px;border-right:3px solid {{sticker.accent}};flex-shrink:0;">
								<img src={{ART_URL}} alt="" width="64" height="64" style="display:block;" />
							</span>
							<span style="display:flex;flex-direction:column;justify-content:center;padding:10px 12px;min-width:0;gap:5px;font-family:'Patrick Hand',cursive;">
								<span style="display:block;font-weight:700;font-size:15px;line-height:1.15;letter-spacing:0.02em;">{{sticker.label}}</span>
								<span style="display:inline-block;align-self:flex-start;padding:2px 7px;background:{{sticker.accent}};color:#fffdf7;font-weight:700;font-size:11px;letter-spacing:0.06em;">{{sticker.sub}}</span>
							</span>
						</span>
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
	get headline(): string {
		const name = (this.args.label || this.args.tool).toUpperCase();
		return `RAN ${name} ON FAHMTOOLS · ZERO UPLOADS`;
	}

	download = () => {
		void downloadStickerCanvas(
			this.headline,
			'FAHMTOOLS · LOCAL',
			'#fffdf7',
			'#1b5e35',
			'#1b5e35',
			`fahmtools-${this.args.tool}.png`,
		);
	};

	<template>
		<div style="display:flex;flex-direction:column;align-items:center;padding:22px 14px;gap:12px;" ...attributes>
			<button
				type="button"
				class="dt-sticker-btn"
				title="Download {{@label}} sticker"
				{{on "click" this.download}}
			>
				<span
					class="dt-sticker-lift"
					style="--dt-sticker-rot:-1.8deg;display:flex;align-items:stretch;max-width:380px;background:#fffdf7;color:var(--canon-primary,#1b5e35);border:3px solid var(--canon-primary,#1b5e35);border-radius:10px;box-shadow:0 0 0 6px #fffdf7,0 8px 20px rgba(0,0,0,0.14);text-align:left;overflow:hidden;"
				>
					<span style="display:flex;align-items:center;justify-content:center;padding:8px 10px;border-right:3px solid var(--canon-primary,#1b5e35);background:color-mix(in srgb,var(--canon-primary,#1b5e35) 10%,#fffdf7);flex-shrink:0;">
						<span role="img" aria-label="FahmTools logo" style="display:block;width:58px;height:58px;background-color:var(--canon-primary,#1b5e35);mask:url('/fahm-logo-mask.png') center/contain no-repeat;-webkit-mask:url('/fahm-logo-mask.png') center/contain no-repeat;"></span>
					</span>
					<span style="display:flex;flex-direction:column;justify-content:center;padding:10px 14px;min-width:0;gap:6px;font-family:'Patrick Hand',cursive;">
						<span style="display:block;font-weight:700;font-size:18px;line-height:1.15;letter-spacing:0.02em;">{{this.headline}}</span>
						<span style="display:inline-block;align-self:flex-start;padding:2px 8px;border-radius:5px;background:var(--canon-primary,#1b5e35);color:#fffdf7;font-weight:700;font-size:11.5px;letter-spacing:0.06em;">FAHMTOOLS · LOCAL</span>
					</span>
				</span>
			</button>
			<span class="dt-sticker-caption" style="margin-top:2px;">Have a sticker! Click to download a print-ready PNG.</span>
		</div>
	</template>
}

export default StickerWall;
