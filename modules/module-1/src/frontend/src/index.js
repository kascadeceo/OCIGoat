import React from 'react';
import { createRoot } from 'react-dom/client';
import { BrowserRouter } from 'react-router-dom';
import { HelmetProvider } from 'react-helmet-async';
import App from './App';

createRoot(document.getElementById('root')).render(
  <HelmetProvider>
    <BrowserRouter basename={process.env.PUBLIC_URL || "/react"}>
      <App />
    </BrowserRouter>
  </HelmetProvider>
);
