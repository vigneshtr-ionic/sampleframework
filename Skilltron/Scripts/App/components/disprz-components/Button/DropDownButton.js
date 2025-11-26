import React from "react";
import {
    AutomationIdPrefixProvider,
    DropdownButton,
} from "@disprz/components";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";

const DropdownButtonWrapper = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-component">
            <AutomationIdPrefixProvider value="disprz-dropdownButton">
                <DropdownButton {...props} />
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DropdownButtonWrapper;
