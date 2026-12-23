import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import './styles/generated/liquid-glass.css';
import './styles/base.css';
import './styles/surfaces.css';
import './styles/components.css';
import { GalleryApp } from './gallery/GalleryApp.tsx';

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <GalleryApp />
  </StrictMode>
);
