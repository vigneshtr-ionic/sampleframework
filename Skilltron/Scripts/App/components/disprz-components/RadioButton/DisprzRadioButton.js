import React from "react";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";
import {
    AutomationIdPrefixProvider,
    DisprzRadioButton as DisprzRadioButtonComponent
} from "@disprz/components";

const DisprzRadioButton = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-component-radio-button">
            <AutomationIdPrefixProvider value="disprz-radio-button">
                <DisprzRadioButtonComponent {...props}/>
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DisprzRadioButton;
