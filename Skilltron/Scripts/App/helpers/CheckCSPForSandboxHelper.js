export const checkCSPForSandbox  = async () => {
    var isSandboxEnabled = false;
    try {
      const response = await fetch(window.location.href, { method: 'HEAD' });
      const cspHeader = response?.headers?.get('Content-Security-Policy');

      if (cspHeader && cspHeader.includes('sandbox')) {
        isSandboxEnabled = true;
      } else {
        isSandboxEnabled = false;
      }
    } catch (error) {
      console.error('Error checking CSP header:', error);
      isSandboxEnabled = false;
    }
    return isSandboxEnabled;
};

export const openPdfInNewTab = (url) => {
    window.open(url, '_blank');
};