/**
 * 1. Static CSS - Includes static CSS that were loaded via index.html
 * 2. App CSS - Main CSS
 * 2. Common Modules - Includes common modules that are required for login/post-login
 * 3. Non Critical Modules - Includes non-critical modules that are required for login
 * 4. Depending on the route - Loads Login Module - Includes modules that are required for login (Loaded on demand)
 * 4. Depending on the route - Loads Post Login Modules - Includes modules that are required after login (Loaded on demand)
 * 5. Non Critical Post Login Modules - Include non-critical modules that are required for post login
 */

 import("./chunks/static-css-chunk");
 import("../Styles/scss/App.scss");
 import("./chunks/common-chunk");
 

