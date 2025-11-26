import React from "react";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";
import {
    AutomationIdPrefixProvider,
    DisprzDropDown as DisprzDropdownComponent,
} from "@disprz/components";

const DisprzDropdown = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-component-dropdown">
            <AutomationIdPrefixProvider value="disprz-checkbox">
                <DisprzDropdownComponent {...props} />
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DisprzDropdown;
