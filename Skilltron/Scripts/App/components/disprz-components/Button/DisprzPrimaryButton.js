import React from "react";
import {
    AutomationIdPrefixProvider,
    PrimaryButton,
} from "@disprz/components";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";

const DisprzPrimaryButton = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-component">
            <AutomationIdPrefixProvider value="disprz-primary-button">
                <PrimaryButton {...props} />
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DisprzPrimaryButton;
