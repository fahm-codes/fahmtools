import { TOOL_MAP } from '../data/registry';
import { ToolSticker } from '../components/ToolWidgets';
import { StrataSuite, FolioSuite, FormaSuite } from './Suites';
import {
  JsonFormatter, RegexTester, CronBuilder, HttpStatusTool,
  UuidGenerator, MetaTagGenerator, RequestBuilder,
} from './DevTools';
import {
  ColourConverter, ContrastChecker, GradientGenerator, PaletteGenerator,
  HarmonyGenerator, TailwindShades, ColourBlindnessSim, PaletteExtractor, PixelPicker,
} from './ColourTools';
import {
  ImageCompressor, ImageConverter, FaviconGenerator, Base64Image,
  MetadataStripper, PlaceholderGenerator, SvgOptimiser, ArtworkEnhancer,
  MatteGenerator, SocialCropper, Watermarker,
} from './ImageTools';
import {
  WordCounter, TextDiff, MarkdownEditor, PxToRem,
  LineHeightCalc, TextScratchpad, LargeType,
} from './TextTools';
import { ImagesToPdf, PdfPageNumbers, PaperSizes } from './PdfTools';
import {
  QrGenerator, BarcodeGenerator, EncodingTools, MorseCode,
  NatoPhonetic, PasswordGenerator, JwtDecoder, BrailleConverter, CipherDecoder,
} from './CodeSecTools';
import {
  BaseConverter, ScientificCalculator, TimeCalculator, UnitConverter, GraphCalculator,
} from './CalcTools';

const REGISTRY = {
  // Suites
  strata: StrataSuite,
  folio: FolioSuite,
  forma: FormaSuite,

  // Social
  'matte-generator': MatteGenerator,
  'social-cropper': SocialCropper,
  watermarker: Watermarker,

  // Colour
  'colour-converter': ColourConverter,
  'contrast-checker': ContrastChecker,
  'gradient-generator': GradientGenerator,
  'harmony-generator': HarmonyGenerator,
  'palette-generator': PaletteGenerator,
  'tailwind-shades': TailwindShades,
  'colour-blindness': ColourBlindnessSim,
  'palette-extractor': PaletteExtractor,
  'pixel-picker': PixelPicker,

  // Images
  'image-compressor': ImageCompressor,
  'image-converter': ImageConverter,
  'favicon-generator': FaviconGenerator,
  'base64-image': Base64Image,
  'metadata-stripper': MetadataStripper,
  'placeholder-generator': PlaceholderGenerator,
  'svg-optimiser': SvgOptimiser,
  'artwork-enhancer': ArtworkEnhancer,

  // Typography & Text
  'word-counter': WordCounter,
  'text-diff': TextDiff,
  'markdown-editor': MarkdownEditor,
  'px-to-rem': PxToRem,
  'line-height': LineHeightCalc,
  'text-scratchpad': TextScratchpad,
  'large-type': LargeType,

  // PDF & Print
  'images-to-pdf': ImagesToPdf,
  'pdf-organiser': FolioSuite,
  'pdf-page-numbers': PdfPageNumbers,
  'paper-sizes': PaperSizes,

  // Dev Tools
  'json-formatter': JsonFormatter,
  'regex-tester': RegexTester,
  'cron-builder': CronBuilder,
  'http-status': HttpStatusTool,
  'uuid-generator': UuidGenerator,
  'meta-tag-generator': MetaTagGenerator,
  'request-builder': RequestBuilder,

  // Codes
  'qr-generator': QrGenerator,
  'barcode-generator': BarcodeGenerator,
  'encoding-tools': EncodingTools,
  'morse-code': MorseCode,
  'nato-phonetic': NatoPhonetic,

  // Security
  'password-generator': PasswordGenerator,
  'jwt-decoder': JwtDecoder,

  // Calculators
  'base-converter': BaseConverter,
  'scientific-calculator': ScientificCalculator,
  'time-calculator': TimeCalculator,
  'unit-converter': UnitConverter,
  'graph-calculator': GraphCalculator,

  // Turbo-nerd
  'braille-converter': BrailleConverter,
  'cipher-decoder': CipherDecoder,
};

export function ToolHost({ id, handoffFile, handoffText, notify, navigate }) {
  const tool = TOOL_MAP[id];
  const Comp = REGISTRY[id];

  if (!tool || !Comp) {
    return (
      <div style={{ padding: 48, textAlign: 'center', display: 'flex', flexDirection: 'column', gap: 12, alignItems: 'center' }}>
        <h2 style={{ margin: 0 }}>Tool not found</h2>
        <button className="canon-btn canon-btn-primary" onClick={() => navigate({ type: 'home' })}>
          Return Home
        </button>
      </div>
    );
  }

  return (
    <div style={{ display: 'flex', flexDirection: 'column' }}>
      <Comp
        key={id}
        handoffFile={handoffFile}
        handoffText={handoffText}
        notify={notify}
        navigate={navigate}
      />
      <div style={{ borderTop: '1px solid var(--border)' }}>
        <ToolSticker tool={tool} notify={notify} />
      </div>
    </div>
  );
}
