import React from "react";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";
import {
    AutomationIdPrefixProvider,
    DisprzToggleSwitch as ToggleSwitch,
} from "@disprz/components";

const DisprzToggleSwitch = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-component-toggleswitch">
            <AutomationIdPrefixProvider value="disprz-toggleswitch">
                <ToggleSwitch {...props} />
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DisprzToggleSwitch;
