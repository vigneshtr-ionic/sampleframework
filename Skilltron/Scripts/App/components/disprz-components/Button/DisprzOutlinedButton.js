import React from "react";
import {
    AutomationIdPrefixProvider,
    OutlinedButton,
} from "@disprz/components";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";

const DisprzOutlinedButton = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-component">
            <AutomationIdPrefixProvider value="disprz-outlined-button">
                <OutlinedButton {...props} />
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DisprzOutlinedButton;
