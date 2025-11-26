import React, { Component } from 'react'
import ModuleFederatedReactAdapter from './ModuleFederatedReactAdapter';
import { LoadingState } from '../model/enum/LoadingState';
import { loadFederatedModule } from '../helpers/ModuleFederationHelper';
import withCommonProps from './hoc/withCommonProps';
import AppHelper from '../AppHelper';

/**
 * ## Introduction
 *
 * This component is used to load a MFE and render it in the DOM via Module Federation.
 * It uses strangler pattern to load the MFE.
 *
 * ## Usages:
 *
 * ```
 * import FederatedMfeStrangler from './FederatedMfeStrangler';
 *
 * const ParentComponent = () => {
 *      return (
 *          <FederatedMfeStrangler mfeImportName={Skilltron.model.FederatedMicroFrontendName.mfeName}>
 *             {(DefaultComponent, commonProps) => <DefaultComponent baseName={"homeMfeRoute"} {...commonProps} />}
 *          </FederatedMfeStrangler>
 *      );
 * }
 * ```
 *
 * ## FAQs:
 *
 * 1. Can I use named exported from an exposed app?
 * > No, currently you cannot use named exports from an exposed app. You can only use default export.
 *
 * 2. Can we customize the loading and error states?
 * > No, currently you cannot customize the loading and error states. You can only use the default loading and error states.
 *
 * 3. What happens if federated app is not loaded from blob?
 * > The component shows a error state.
 *
 */

class FederatedMfeStrangler extends Component {
    constructor(props) {
        super(props);
        this.state = {
            loadingState: LoadingState.FETCHING,
            error: "",
        };
        if(this.props.showLoadingMask)
            Skilltron.app.AppHelper.showLoadingMask({ text: this.props.loadingMessage});

        this.renderMfe = this.renderMfe.bind(this);
        loadFederatedModule(this.props.mfeImportName).then((exportedModule) => {
            if(this.props.expectedComponent) {
                if (!exportedModule[this.props.expectedComponent]) {
                    throw new Error("No export component found in the remote module");
                }
                this.DefaultComponent = exportedModule[this.props.expectedComponent];
            }
            else {
                if (!exportedModule.default) {
                    throw new Error("No default export found in the remote module");
                }
                this.DefaultComponent = exportedModule.default;
            }

            if(this.props.showLoadingMask)
                Skilltron.app.AppHelper.hideLoadingMask();

            this.setState({
                loadingState: LoadingState.FETCHED_AND_AVAILABLE
            })
        }).catch((error) => {
            console.error(error)
            this.setState({
                error: error.message,
                loadingState: LoadingState.ERROR
            })
        });
    }

    renderMfe() {
        //TODO: Add loading and error/reattempt states for MFE
        //TODO: Add a logger for MFE
        switch (this.state.loadingState) {
            case LoadingState.FETCHING:
                if(this.props.showLoadingMask)
                    return 
                return <div>Loading...</div>;
            case LoadingState.ERROR:
                return <div>Error...</div>;
            case LoadingState.FETCHED_AND_AVAILABLE:
                const { mfeImportName, children, ...rest } = this.props;
                return this.props.children(this.DefaultComponent, rest);
        }
    }

    render() {
        // TODO: Add a fallback URL so that it can render old iframe app.
        return (
            <ModuleFederatedReactAdapter ctrCls={`full-height ${this.props.ctrCls}`}>
                {this.renderMfe()}
            </ModuleFederatedReactAdapter>
        );
    }
}

FederatedMfeStrangler.propTypes = {
    mfeImportName: React.PropTypes.string.isRequired,
    user: React.PropTypes.object.isRequired,
    userContext: React.PropTypes.oneOf(
        Object.values(AppHelper.UserContexts)
    ),
    expectedComponent: React.PropTypes.string,
    ctrCls: React.PropTypes.string,
    showLoadingMask: React.PropTypes.bool,
    loadingMessage: React.PropTypes.string
}

FederatedMfeStrangler.defaultProps = {
    ctrCls: "",
    showLoadingMask: false,
    loadingMessage: ""
}

export default withCommonProps(FederatedMfeStrangler);
