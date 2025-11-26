import React from "react";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";
import {
    AutomationIdPrefixProvider,
    DisprzFilter as DisprzFilterComponent
} from "@disprz/components";

const DisprzFilter = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-component-filter">
            <AutomationIdPrefixProvider value="disprz-filter">
                <DisprzFilterComponent {...props}/>
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DisprzFilter;
