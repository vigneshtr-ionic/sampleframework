import React from "react";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";
import {
    AutomationIdPrefixProvider,
    DisprzSort as DisprzSortComponent,
} from "@disprz/components";

const DisprzSort = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls={`disprz-component-sort ${props.ctrCls}`}>
            <AutomationIdPrefixProvider value="disprz-sort">
                <DisprzSortComponent {...props} />
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
}

export default DisprzSort;