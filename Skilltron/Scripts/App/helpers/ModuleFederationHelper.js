const initializeFederatedRemoteEntry = function (exposedName, remoteEntryUrl) {
    return new Promise((resolve, reject) => {
        // const urlParams = new URLSearchParams(window.location.search)
        // const version = urlParams.get('app1VersionParam')
        // This part depends on how you plan on hosting and versioning your federated modules
        // const remoteUrlWithVersion = 'http://localhost:3001/' + version + '/remoteEntry.js'
        const script = document.createElement('script');
        script.src = remoteEntryUrl;
        script.async = true;
        script.onload = () => {
            const proxy = {
                get: (request) => window[exposedName].get(request),
                init: (arg) => {
                    try {
                        return window[exposedName].init(arg)
                    } catch (e) {
                        throw new Error(`Remote container already initialized with module name ${exposedName}`)
                    }
                }
            }
            resolve(proxy)
        }
        script.onerror = reject;
        document.head.appendChild(script);
    });
};

const loadFederatedModule = async function (importName, module = ".") {
    // TODO: Check if reactLibrary dev and prod can be initialized at the same time

    const isDevelopment = process.env.NODE_ENV === "development";
    const federatedRemote = Skilltron.app.AppHelper.getFederatedRemotes()[importName];
    if (!federatedRemote) {
        throw new Error(`No federated remote found for ${importName}`)
    }

    let remoteEntryUrl = isDevelopment ? federatedRemote.devUrl ?? federatedRemote.url : federatedRemote.url;
    if (!remoteEntryUrl) {
        throw new Error(`No remote entry url found for LogoLoader for ${importName}`);
    }

    let container = window[federatedRemote.name];

    // Check if this remote has already been loaded
    if (!container) {
        // Initializes the shared scope. Fills it with known provided modules from this build and all remotes
        await __webpack_init_sharing__('default');
        if(remoteEntryUrl.includes("-latest/")){ // if azure cdn ruled url
            try {
                const response = await fetch(remoteEntryUrl, {
                    method: 'HEAD', 
                    redirect: 'follow'
                });
                remoteEntryUrl = response.url;  
            } catch (error) {
                console.error('Error fetching MFE redirected URL:', error);
            }
        }

        container = await initializeFederatedRemoteEntry(federatedRemote.name, remoteEntryUrl);

        if (!container) {
            throw new Error(`Failed to load the remote container ${importName}`);
        }

        // Initialize the container, it may provide shared modules
        await container.init(__webpack_share_scopes__.default);
    }

    const factory = await container.get(module)
    const Module = factory();
    if (!module) {
        throw new Error(`No module found for ${importName}`);
    }
    return Module;
};

export { loadFederatedModule };
