import React from "react";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";
import {
    AutomationIdPrefixProvider,
    DisprzTextField as DisprzTextFieldComponent,
} from "@disprz/components";

const DisprzTextField = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-component-text-field">
            <AutomationIdPrefixProvider value="disprz-textfiled">
                <DisprzTextFieldComponent {...props} />
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DisprzTextField;
    