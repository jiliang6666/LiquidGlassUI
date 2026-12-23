import React from 'react';

export type LGIconName =
  | 'sparkles' | 'paintpalette' | 'textformat' | 'sliders' | 'chart' | 'signpost' | 'bell'
  | 'command' | 'window' | 'sidebarLeft' | 'sidebarRight' | 'flag' | 'drop' | 'search'
  | 'close' | 'check' | 'plus' | 'minus' | 'chevronLeft' | 'chevronRight' | 'chevronUp' | 'chevronDown'
  | 'chevronUpDown' | 'arrowRight' | 'arrowUp' | 'arrowDown' | 'arrowLeft' | 'refresh'
  | 'sun' | 'moon' | 'monitor' | 'eye' | 'eyeOff' | 'copy' | 'trash' | 'edit' | 'settings'
  | 'info' | 'warning' | 'error' | 'success' | 'star' | 'starHalf' | 'heart' | 'bookmark'
  | 'calendar' | 'clock' | 'upload' | 'download' | 'folder' | 'file' | 'cube' | 'layers'
  | 'home' | 'grid' | 'list' | 'table' | 'gauge' | 'users' | 'user' | 'tag' | 'link' | 'pin'
  | 'lock' | 'key' | 'globe' | 'zap' | 'undo' | 'redo' | 'more' | 'filter' | 'sort' | 'play'
  | 'image' | 'send' | 'help' | 'externalLink' | 'menu' | 'maximize' | 'minimize' | 'rotate'
  | 'palette' | 'wand' | 'dock' | 'hand';

export interface LGIconProps {
  name: LGIconName | string;
  size?: number;
  strokeWidth?: number;
  className?: string;
  style?: React.CSSProperties;
  filled?: boolean;
  'aria-hidden'?: boolean;
}

const PATHS: Record<string, React.ReactNode> = {
  sparkles: (
    <>
      <path d="M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8L12 3z" />
      <path d="M19 3v3M20.5 4.5h-3M5 17v2.5M6.25 18.25h-2.5" />
    </>
  ),
  paintpalette: (
    <>
      <path d="M12 3a9 9 0 1 0 0 18c1.1 0 2-.9 2-2 0-.5-.2-1-.5-1.3-.3-.3-.5-.8-.5-1.2 0-1.1.9-2 2-2h2.2A3.8 3.8 0 0 0 21 10.7C21 6.4 17 3 12 3z" />
      <circle cx="8" cy="10" r="1.2" fill="currentColor" stroke="none" />
      <circle cx="11.5" cy="7.5" r="1.2" fill="currentColor" stroke="none" />
      <circle cx="15.5" cy="8.5" r="1.2" fill="currentColor" stroke="none" />
      <circle cx="8.5" cy="14" r="1.2" fill="currentColor" stroke="none" />
    </>
  ),
  palette: (
    <>
      <path d="M12 3a9 9 0 1 0 0 18c1.1 0 2-.9 2-2 0-.5-.2-1-.5-1.3-.3-.3-.5-.8-.5-1.2 0-1.1.9-2 2-2h2.2A3.8 3.8 0 0 0 21 10.7C21 6.4 17 3 12 3z" />
      <circle cx="8" cy="10" r="1.2" fill="currentColor" stroke="none" />
      <circle cx="12" cy="7.5" r="1.2" fill="currentColor" stroke="none" />
      <circle cx="15.5" cy="9" r="1.2" fill="currentColor" stroke="none" />
    </>
  ),
  textformat: (
    <>
      <path d="M4 18l4.5-11h1L14 18M5.8 14h6.4" />
      <path d="M15.5 18v-5.5a2.5 2.5 0 0 1 5 0V18M15.5 15.5h5" />
    </>
  ),
  sliders: (
    <>
      <path d="M4 7h10M18 7h2M4 12h4M12 12h8M4 17h12M20 17h0" />
      <circle cx="16" cy="7" r="2" />
      <circle cx="10" cy="12" r="2" />
      <circle cx="18" cy="17" r="2" />
    </>
  ),
  chart: (
    <>
      <path d="M4 19V5M4 19h16" />
      <path d="M8 15l3.5-4 3 2.5L19 8" />
    </>
  ),
  signpost: (
    <>
      <path d="M12 3v18M5 7h11l3 2.5L16 12H5V7z" />
    </>
  ),
  bell: (
    <>
      <path d="M6 16v-5a6 6 0 1 1 12 0v5l1.8 2H4.2L6 16z" />
      <path d="M10 20a2 2 0 0 0 4 0" />
    </>
  ),
  command: (
    <path d="M9 9V6a3 3 0 1 0-3 3h12a3 3 0 1 0-3-3v12a3 3 0 1 0 3-3H6a3 3 0 1 0 3 3V9z" />
  ),
  window: (
    <>
      <rect x="3" y="4" width="18" height="16" rx="2.5" />
      <path d="M3 9h18" />
      <circle cx="6.5" cy="6.5" r="0.8" fill="currentColor" stroke="none" />
      <circle cx="9.2" cy="6.5" r="0.8" fill="currentColor" stroke="none" />
    </>
  ),
  sidebarLeft: (
    <>
      <rect x="3" y="4" width="18" height="16" rx="2.5" />
      <path d="M9 4v16" />
    </>
  ),
  sidebarRight: (
    <>
      <rect x="3" y="4" width="18" height="16" rx="2.5" />
      <path d="M15 4v16" />
    </>
  ),
  flag: <path d="M5 21V4m0 0h11l-2 4 2 4H5" />,
  drop: <path d="M12 3s6 6.8 6 11a6 6 0 1 1-12 0c0-4.2 6-11 6-11z" />,
  search: (
    <>
      <circle cx="11" cy="11" r="6.5" />
      <path d="M16 16l4.5 4.5" />
    </>
  ),
  close: <path d="M6 6l12 12M18 6L6 18" />,
  check: <path d="M5 12.5l4.5 4.5L19 7.5" />,
  plus: <path d="M12 5v14M5 12h14" />,
  minus: <path d="M5 12h14" />,
  chevronLeft: <path d="M15 5l-7 7 7 7" />,
  chevronRight: <path d="M9 5l7 7-7 7" />,
  chevronUp: <path d="M5 15l7-7 7 7" />,
  chevronDown: <path d="M5 9l7 7 7-7" />,
  chevronUpDown: <path d="M8 9l4-4 4 4M8 15l4 4 4-4" />,
  arrowRight: <path d="M5 12h14m-5-5l5 5-5 5" />,
  arrowLeft: <path d="M19 12H5m5-5l-5 5 5 5" />,
  arrowUp: <path d="M12 19V5m-5 5l5-5 5 5" />,
  arrowDown: <path d="M12 5v14m-5-5l5 5 5-5" />,
  refresh: (
    <>
      <path d="M20 11a8 8 0 1 0 2 5.3" />
      <path d="M20 5v6h-6" />
    </>
  ),
  sun: (
    <>
      <circle cx="12" cy="12" r="4" />
      <path d="M12 2.5v2.2M12 19.3v2.2M2.5 12h2.2M19.3 12h2.2M5.3 5.3l1.5 1.5M17.2 17.2l1.5 1.5M18.7 5.3l-1.5 1.5M6.8 17.2l-1.5 1.5" />
    </>
  ),
  moon: <path d="M19.5 14.5A8 8 0 0 1 9.5 4.5a7.5 7.5 0 1 0 10 10z" />,
  monitor: (
    <>
      <rect x="3" y="4" width="18" height="12" rx="2" />
      <path d="M8 20h8M12 16v4" />
    </>
  ),
  eye: (
    <>
      <path d="M2.5 12s3.5-6.5 9.5-6.5 9.5 6.5 9.5 6.5-3.5 6.5-9.5 6.5S2.5 12 2.5 12z" />
      <circle cx="12" cy="12" r="2.8" />
    </>
  ),
  eyeOff: (
    <>
      <path d="M4 4l16 16M9.9 9.9A3 3 0 0 0 14.1 14.1M6.3 6.3C3.9 8.1 2.5 12 2.5 12s3.5 6.5 9.5 6.5c1.8 0 3.4-.5 4.8-1.2M10.5 5.7A9.4 9.4 0 0 1 12 5.5c6 0 9.5 6.5 9.5 6.5a16.4 16.4 0 0 1-2.8 3.8" />
    </>
  ),
  copy: (
    <>
      <rect x="9" y="9" width="11" height="11" rx="2" />
      <path d="M15 9V6a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v7a2 2 0 0 0 2 2h3" />
    </>
  ),
  trash: (
    <>
      <path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13M10 11v5M14 11v5" />
    </>
  ),
  edit: <path d="M4 20h4L19 9l-4-4L4 16v4zM13 7l4 4" />,
  settings: (
    <>
      <circle cx="12" cy="12" r="3" />
      <path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09a1.65 1.65 0 0 0-1-1.51 1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09a1.65 1.65 0 0 0 1.51-1 1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9c.26.6.77 1 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z" />
    </>
  ),
  info: (
    <>
      <circle cx="12" cy="12" r="9" />
      <path d="M12 11v5M12 8h.01" />
    </>
  ),
  warning: (
    <>
      <path d="M12 4l9 16H3L12 4z" />
      <path d="M12 10v4M12 17h.01" />
    </>
  ),
  error: (
    <>
      <circle cx="12" cy="12" r="9" />
      <path d="M9 9l6 6M15 9l-6 6" />
    </>
  ),
  success: (
    <>
      <circle cx="12" cy="12" r="9" />
      <path d="M8.5 12.5l2.5 2.5 4.8-5.2" />
    </>
  ),
  star: <path d="M12 3.2l2.6 5.4 6 .85-4.35 4.2 1.05 5.95L12 16.8 6.7 19.6l1.05-5.95L3.4 9.45l6-.85L12 3.2z" />,
  starHalf: (
    <>
      <path d="M12 3.2l2.6 5.4 6 .85-4.35 4.2 1.05 5.95L12 16.8 6.7 19.6l1.05-5.95L3.4 9.45l6-.85L12 3.2z" />
      <path d="M12 3.2v13.6L6.7 19.6l1.05-5.95L3.4 9.45l6-.85L12 3.2z" fill="currentColor" stroke="none" />
    </>
  ),
  heart: <path d="M12 20s-7.5-4.6-9-9.2C1.9 7.2 4.4 4 7.8 4c2 0 3.4 1.1 4.2 2.4C12.8 5.1 14.2 4 16.2 4c3.4 0 5.9 3.2 4.8 6.8C19.5 15.4 12 20 12 20z" />,
  bookmark: <path d="M6 4h12v16l-6-4-6 4V4z" />,
  calendar: (
    <>
      <rect x="3.5" y="5" width="17" height="15.5" rx="2.5" />
      <path d="M3.5 9.5h17M8 3v4M16 3v4" />
    </>
  ),
  clock: (
    <>
      <circle cx="12" cy="12" r="9" />
      <path d="M12 7v5l3.5 2" />
    </>
  ),
  upload: (
    <>
      <path d="M12 16V4m-5 5l5-5 5 5" />
      <path d="M4 16v2.5A1.5 1.5 0 0 0 5.5 20h13a1.5 1.5 0 0 0 1.5-1.5V16" />
    </>
  ),
  download: (
    <>
      <path d="M12 4v12m-5-5l5 5 5-5" />
      <path d="M4 16v2.5A1.5 1.5 0 0 0 5.5 20h13a1.5 1.5 0 0 0 1.5-1.5V16" />
    </>
  ),
  folder: <path d="M3.5 6.5h6l2 2h9v9a2 2 0 0 1-2 2h-13a2 2 0 0 1-2-2v-11z" />,
  file: (
    <>
      <path d="M6 3.5h8l4 4v13H6v-17z" />
      <path d="M14 3.5v4h4M9 12h6M9 15.5h4.5" />
    </>
  ),
  cube: (
    <>
      <path d="M12 3l8 4.5v9L12 21l-8-4.5v-9L12 3z" />
      <path d="M4 7.5l8 4.5 8-4.5M12 12v9" />
    </>
  ),
  layers: (
    <>
      <path d="M12 4l9 5-9 5-9-5 9-5z" />
      <path d="M3 13l9 5 9-5" />
    </>
  ),
  home: <path d="M4 10.5L12 4l8 6.5V19a1.5 1.5 0 0 1-1.5 1.5H14v-6h-4v6H5.5A1.5 1.5 0 0 1 4 19v-8.5z" />,
  grid: (
    <>
      <rect x="4" y="4" width="6.5" height="6.5" rx="1.5" />
      <rect x="13.5" y="4" width="6.5" height="6.5" rx="1.5" />
      <rect x="4" y="13.5" width="6.5" height="6.5" rx="1.5" />
      <rect x="13.5" y="13.5" width="6.5" height="6.5" rx="1.5" />
    </>
  ),
  list: <path d="M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01" />,
  table: (
    <>
      <rect x="3.5" y="4.5" width="17" height="15" rx="2" />
      <path d="M3.5 9.5h17M3.5 14.5h17M9.5 9.5v10" />
    </>
  ),
  gauge: (
    <>
      <path d="M4.5 16.5a8.5 8.5 0 1 1 15 0" />
      <path d="M12 14l4.2-4.2" />
      <circle cx="12" cy="14" r="1.4" fill="currentColor" stroke="none" />
    </>
  ),
  users: (
    <>
      <circle cx="9.5" cy="8.5" r="3" />
      <path d="M3.5 19a6 6 0 0 1 12 0" />
      <circle cx="16.5" cy="9.5" r="2.3" />
      <path d="M15.8 14.2a4.6 4.6 0 0 1 4.7 4.8" />
    </>
  ),
  user: (
    <>
      <circle cx="12" cy="8" r="3.5" />
      <path d="M5 19.5a7 7 0 0 1 14 0" />
    </>
  ),
  tag: (
    <>
      <path d="M20 12.5L11.5 21 3 12.5V4h8.5L20 12.5z" />
      <circle cx="7.5" cy="8.5" r="1.2" fill="currentColor" stroke="none" />
    </>
  ),
  link: (
    <path d="M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1.5 1.5M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1.5-1.5" />
  ),
  pin: <path d="M15 4l5 5-4 2-3 4-4-4 4-3 2-4zM9 15l-5 5" />,
  lock: (
    <>
      <rect x="5" y="10.5" width="14" height="10" rx="2" />
      <path d="M8.5 10.5V7.5a3.5 3.5 0 0 1 7 0v3" />
    </>
  ),
  key: (
    <>
      <circle cx="8" cy="14" r="4" />
      <path d="M11.2 11.2L20 4m-3 2.5l2.5 2.5m-4.5-.5l2 2" />
    </>
  ),
  globe: (
    <>
      <circle cx="12" cy="12" r="9" />
      <path d="M3 12h18M12 3a13.5 13.5 0 0 1 0 18M12 3a13.5 13.5 0 0 0 0 18" />
    </>
  ),
  zap: <path d="M13 2.5L4.5 13.5H11l-1 8L19.5 10.5H13l0-8z" />,
  undo: (
    <>
      <path d="M7 9H4V6" />
      <path d="M4 9a8 8 0 1 1 2.2 8.2" />
    </>
  ),
  redo: (
    <>
      <path d="M17 9h3V6" />
      <path d="M20 9a8 8 0 1 0-2.2 8.2" />
    </>
  ),
  more: (
    <>
      <circle cx="5.5" cy="12" r="1.4" fill="currentColor" stroke="none" />
      <circle cx="12" cy="12" r="1.4" fill="currentColor" stroke="none" />
      <circle cx="18.5" cy="12" r="1.4" fill="currentColor" stroke="none" />
    </>
  ),
  filter: <path d="M3.5 5h17l-6.5 7.5V19l-4-2v-4.5L3.5 5z" />,
  sort: <path d="M7 4v16m0 0l-3-3m3 3l3-3M17 20V4m0 0l-3 3m3-3l3 3" />,
  play: <path d="M7 5l12 7-12 7V5z" />,
  image: (
    <>
      <rect x="3.5" y="4.5" width="17" height="15" rx="2.5" />
      <circle cx="8.8" cy="9.2" r="1.5" />
      <path d="M4.5 17l4.5-4.5 3.5 3.5 2.5-2.5 4.5 4.5" />
    </>
  ),
  send: <path d="M21 3L10 14M21 3l-6.5 18-4-7-7-4L21 3z" />,
  help: (
    <>
      <circle cx="12" cy="12" r="9" />
      <path d="M9.5 9.2a2.6 2.6 0 0 1 5 1c0 1.8-2.5 2.2-2.5 3.8M12 17h.01" />
    </>
  ),
  externalLink: <path d="M14 4h6v6M20 4L10 14M18 14v5a1.5 1.5 0 0 1-1.5 1.5h-11A1.5 1.5 0 0 1 4 19V7.5A1.5 1.5 0 0 1 5.5 6H10" />,
  menu: <path d="M4 7h16M4 12h16M4 17h16" />,
  maximize: <path d="M4 9V4h5M20 9V4h-5M4 15v5h5M20 15v5h-5" />,
  minimize: <path d="M9 4v5H4M15 4v5h5M9 20v-5H4M15 20v-5h5" />,
  rotate: (
    <>
      <path d="M20 12a8 8 0 1 1-2.3-5.6L20 8.5" />
      <path d="M20 3.5v5h-5" />
    </>
  ),
  wand: (
    <>
      <path d="M4 20L15 9m-2-2l2 2m1.5-5.5V5M19 6.5h-1.5M18 12l.6-1.4M10 3l.6 1.4" />
    </>
  ),
  dock: (
    <>
      <rect x="3" y="4" width="18" height="16" rx="2.5" />
      <rect x="6" y="13.5" width="12" height="3.5" rx="1.5" />
    </>
  ),
  hand: <path d="M9 11V5.5a1.5 1.5 0 0 1 3 0V11m0-1V4a1.5 1.5 0 0 1 3 0v7m0-1V6a1.5 1.5 0 0 1 3 0v8a6 6 0 0 1-6 6h-1a6 6 0 0 1-5-2.7L3.7 13a1.5 1.5 0 0 1 2.5-1.7L9 14" />,
};

export function LGIcon({
  name,
  size = 16,
  strokeWidth = 1.7,
  className,
  style,
  filled = false,
  'aria-hidden': ariaHidden = true,
}: LGIconProps) {
  const path = PATHS[name] ?? PATHS.cube;
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill={filled ? 'currentColor' : 'none'}
      stroke="currentColor"
      strokeWidth={strokeWidth}
      strokeLinecap="round"
      strokeLinejoin="round"
      className={className}
      style={{ display: 'inline-block', flexShrink: 0, ...style }}
      aria-hidden={ariaHidden}
    >
      {path}
    </svg>
  );
}
