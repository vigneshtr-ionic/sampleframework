import React from "react";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";
import {
    AutomationIdPrefixProvider,
    DisprzTextArea as DisprzTextAreaComponent,
} from "@disprz/components";

const DisprzTextArea = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-component-text-area">
            <AutomationIdPrefixProvider value="disprz-textarea">
                <DisprzTextAreaComponent {...props} />
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DisprzTextArea;
