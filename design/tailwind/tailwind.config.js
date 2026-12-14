/** Lokma MVP screens: the app's colours and font as Tailwind names (same values as app/lib/core/theme.dart). */
module.exports = {
  content: ['./*.html'],
  theme: {
    extend: {
      fontFamily: { sans: ['"IBM Plex Sans Arabic"', 'system-ui', 'sans-serif'] },
      colors: {
        ink: '#141414',
        accent: { DEFAULT: '#EA580C', deep: '#C2410C' },
        'ai-tint': '#FFE8D4',
        'ai-soft': '#FFF1E6',
        'ai-ink': '#7C2D12',
        muted: '#5C5C5C',
        subtle: '#6B6B6B',
        line: '#E3E3E3',
        divider: '#EDEDED',
        field: '#FAFAFA',
        panel: '#F7F7F7',
        chip: { DEFAULT: '#F2F2F2', soft: '#F4F4F4' },
        safe: { DEFAULT: '#067647', soft: '#ECFDF3' },
        warn: { DEFAULT: '#B42318', soft: '#FEF3F2' },
      },
    },
  },
};
