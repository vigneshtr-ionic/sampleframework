import React from "react";
import { DisprzTag, AutomationIdPrefixProvider } from '@disprz/components';
import ModuleFederatedReactAdapter from "../ModuleFederatedReactAdapter";

const Tag = (props) => {

    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-tag-container">
            <AutomationIdPrefixProvider value="disprz-tag">
                <DisprzTag {...props} />
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    )
}

export default Tag;
