import React from "react";
import { loadFederatedModule } from "../helpers/ModuleFederationHelper";

/**
 * ## Introduction
 *
 * This is a wrapper component to load the children with the latest version of React and ReactDOM using Module Federation
 *
 * ## Things you can load as children:
 * 1. Any Disprz Component
 * 2. Module Federated MFE
 * 3. Any React Component with hooks or latest React features
 *
 * ## Usages:
 *
 * ### Using a Disprz Component
 *
 * ```js
 * import { PrimaryButton, AutomationIdPrefixProvider } from '@disprz/components';
 *
 * render(){
 *  return (
 *      <ModuleFederatedReactAdapter ctrCls="container">
 *          <div>I'm rendering on New React Component</div>  // This is a normal react component
 *          <AutomationIdPrefixProvider value="screen-name">
 *              <PrimaryButton label="Test" uniqueId="1684331086983" onClick={() => alert("clicked")} /> // This is a Disprz Component
 *          </AutomationIdPrefixProvider>
 *      </ModuleFederatedReactAdapter>
 *  );
 * }
 * ```
 *
 * ### Using a Module Federated MFE
 *
 * Please refer to the [FederatedMfeStrangler](./FederatedMfeStrangler.js) component for more details
 *
 * ### Using a React Component with hooks or latest React features
 *
 * ```js
 * import React, { useEffect } from "react-library/react";  // This is important
 *
 * const MyComponent = () => {
 *  useEffect(()=>{
 *      console.log("I'm a hook");
 *  }, []);
 *
 *  return (
 *     <div>I'm rendering on New React Component</div>  // This is a normal react component
 *  );
 * }
 *
 * const ParentComponent = () => {
 *  return (
 *      <ModuleFederatedReactWrapper ctrCls="container">
 *         <MyComponent />
 *     </ModuleFederatedReactWrapper>
 *  );
 * }
 * ```
 *
 * ### FAQs:
 * 1. What version of Disprz Components will be loaded?
 * `The version is configured on the Logo_Override file. You can change the version there.`
 *
 * 2. What happens if federated app is not loaded from blob?
 * > Yet to be handled, currently fails silently
 *
 * 3. What if Disprz Components failed to load from blob?
 * > This will result in a whole Skilltron down. Yet to be handled.
 *
 */

class ModuleFederatedReactAdapter extends React.Component {
    constructor(props) {
        super(props);
        this.refHold = null;
    }

    loadChildrenWithLatestReact = async (canHydrate) => {
        const newReact = await import("react-library/react");
        this.newReactDOM = await import("react-library/react-dom");
        const { children } = this.props;
        if (
            typeof newReact !== "undefined" &&
            typeof this.newReactDOM !== "undefined" &&
            children != null
        ) {
            const { type, props = {} } = children; // TODO: Resolve the type error and create a shadow DOM for the children
            let element = null;
            switch (true) {
                case typeof children === "function":
                    element = newReact.createElement(
                        newReact.Fragment,
                        {},
                        children()
                    );
                    break;
                case typeof children === "string":
                    element = newReact.createElement(
                        newReact.Fragment,
                        {},
                        children
                    );
                    break;
                case Array.isArray(children):
                    element = newReact.createElement(
                        newReact.Fragment,
                        {},
                        ...children
                    );
                    break;
                default:
                    element = newReact.createElement(
                        type,
                        props,
                        props.children
                    );
            }

            if (!this.refHold) {
                console.warn(`Ref is not available for ${canHydrate ? "hydrate" : "render"}, component unmounted`);
                return;
            }

            if (canHydrate) {
                this.newReactDOM.hydrate(element, this.refHold);
            } else {
                this.newReactDOM.render(element, this.refHold);
            }
        }
    };

    componentDidMount() {
        this.loadChildrenWithLatestReact();
    }

    componentDidUpdate() {
        this.loadChildrenWithLatestReact(true);
    }

    componentWillUnmount() {
        if (this.refHold && typeof this.newReactDOM !== "undefined") {
            this.newReactDOM.unmountComponentAtNode(this.refHold);
        }
    }

    render() {
        return (
            <div
                className={`module-federated-react-wrapper ${this.props.ctrCls}`}
                ref={(ref) => {
                    this.refHold = ref;
                }}
            />
        );
    }
}

ModuleFederatedReactAdapter.propTypes = {
    ctrCls: React.PropTypes.string,
};

ModuleFederatedReactAdapter.defaultProps = {
    ctrCls: "",
};

export default ModuleFederatedReactAdapter;
