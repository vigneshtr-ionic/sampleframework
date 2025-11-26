import React from "react-library/react";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";
import {
    DisprzSearchBar as DisprzSearchbarComponent,
    AutomationIdPrefixProvider
} from "@disprz/components";

const DisprzSearchbar = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-component">
            <AutomationIdPrefixProvider value="disprz-snackbar">
                <DisprzSearchbarComponent {...props}/>
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DisprzSearchbar;
