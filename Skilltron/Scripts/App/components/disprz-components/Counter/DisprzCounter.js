import React from "react";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";
import {
    AutomationIdPrefixProvider,
    DisprzCounter as DisprzCounterComponent,
} from "@disprz/components";

const DisprzCounter = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls={`disprz-component-counter ${props.ctrCls}`}>
            <AutomationIdPrefixProvider value="disprz-checkbox">
                <DisprzCounterComponent {...props} />
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DisprzCounter;
