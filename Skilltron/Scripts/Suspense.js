import React from "react";
import SeasonalLoadingMask from "../Scripts/App/components/SeasonalLoadingMask";

/**
 * - Suspense lets your components wait for something until they can render
 * - Here Suspense wait for js-chunks & overrides to download
 * - Suspense shows a loading mask until they get downloaded
 * - Overrides are loaded once per chunk name
 * - Overrides fail silently if the files are not available
 */

class Suspense extends React.Component {
    constructor(props) {
        super(props);
        this.state = {
            loadingState: "loading",
            error: ""
        };
    }

    componentDidMount() {
        switch (this.props.chunkName) {
            case Skilltron.model.ChunkName.LOGIN:
                import("./chunks/login-chunk")
                    .then(() => {
                        this.loadOverrides();
                    })
                    .catch((error) => {
                        this.setState({ error: error, loadingState: "error" })
                        console.error("The error is error", error);
                    });
                break;
            case Skilltron.model.ChunkName.POST_LOGIN:
                import("./chunks/post-login-chunk")
                    .then(() => {
                        this.loadOverrides();
                    })
                    .catch((error) => {
                        this.setState({ error: error, loadingState: "error" })
                        console.error("The error is error", error);
                    });
                break;
            case Skilltron.model.ChunkName.NONE:
                // Doesn't require any chunk to download. Mostly navigating to some other URL or only common chunk is enough
                break;
            default:
                this.setState({
                    loadingState: "error",
                    error: `Failed loading the Chunk ${this.props.chunkName}`
                });
                console.error("Failed loading the Chunk", this.props.chunkName);
        }
    }

    loadOverrides() {
        Promise.all([
            this.loadGlobalOverrides(),
            this.loadClientSpecificOverrides(),
            this.loadClientSpecificCssOverrides(),
        ]).then((res) => {
            console.log("The overrides status are", res);
        }).finally(() => {
            this.setState({ loadingState: "loaded" });
        });
    }


    loadClientSpecificOverrides() {
        const clientIdentifier = LogoLoader?.getLogoConfig()?.clientIdentifier;
        if (clientIdentifier && this.props.chunkName) {
            return Skilltron.app.SimpleFileHelper.loadClientSpecificCssOrJsOverrides(
                this.getOverrideFilePath(
                    clientIdentifier,
                    Skilltron.model.OverrideFileExtensions.JS
                ),
                this.getOverrideTagId(
                    Skilltron.model.OverrideFileExtensions.JS
                ),
                Skilltron.model.OverrideFileExtensions.JS
            );
        }
        return Promise.resolve();
    }

    loadClientSpecificCssOverrides() {
        const clientIdentifier = LogoLoader?.getLogoConfig()?.clientIdentifier;
        if (clientIdentifier && this.props.chunkName) {
            return Skilltron.app.SimpleFileHelper.loadClientSpecificCssOrJsOverrides(
                this.getOverrideFilePath(
                    clientIdentifier,
                    Skilltron.model.OverrideFileExtensions.CSS
                ),
                this.getOverrideTagId(
                    Skilltron.model.OverrideFileExtensions.CSS
                ),
                Skilltron.model.OverrideFileExtensions.CSS
            );
        } else Promise.resolve();
    }

    loadGlobalOverrides() {
        // Load general overrides
        if (this.props.chunkName) {
            return Skilltron.app.SimpleFileHelper.loadClientSpecificCssOrJsOverrides(
                `https://disprzcdn.disprz.com/skilltronassetspublic/appassets/custom_disprz.js?v=${Date.now()}`,
                `global-override-${this.props.chunkName}-${Skilltron.model.OverrideFileExtensions.JS}`,
                Skilltron.model.OverrideFileExtensions.JS
            );
        }
        return Promise.resolve();
    }

    getOverrideFilePath(clientIdentifier, fileTypeExtension) {
        return `https://disprzcdn.disprz.com/skilltronassetspublic/appassets/disprz_${clientIdentifier.toLowerCase()}.${fileTypeExtension}?t=${Date.now()}`;
    }

    getOverrideTagId(fileType) {
        return `client-override-${this.props.chunkName}-${fileType}`;
    }

    render() {
        if (this.state.loadingState === "loaded") {
            return this.props.children();
        } else if (this.state.loadingState === "loading") {
            if (this.props.chunkName === Skilltron.model.ChunkName.POST_LOGIN) {
                return <SeasonalLoadingMask />;
            }
            return (
                <SkilltronUI.util.LoadingMask shown={true} />
            );
        } else {
            // Renders only when chunk fails to download
            return (
                <div
                    style={{
                        height: "100vh",
                        width: "100%",
                        backgroundColor: "#fcfcfc",
                        display: "flex",
                        alignItems: "center",
                        justifyContent: "center",
                        color: "#333",
                        fontSize: "30px",
                        textAlign: "center",
                        flexDirection: "column"
                    }}
                >
                    {S.getLocaleText("suspense.errorMessage")}
                    <AppButton buttonLabel={S.getLocaleText("common.makeCopy")} clickHandler={() => {
                        console.log(this.state.error)
                        copyToClipboard(`Error is: ${this.state.error ? this.state.error : "NA"}`)
                    }} />
                </div>
            );
        }
    }
}

Suspense.defaultProps = {
    children: () => { }
};

Suspense.propTypes = {
    children: React.PropTypes.func,
    chunkName: React.PropTypes.oneOf([
        Skilltron.model.ChunkName.LOGIN,
        Skilltron.model.ChunkName.POST_LOGIN,
    ]).isRequired,
};

export default Suspense;
