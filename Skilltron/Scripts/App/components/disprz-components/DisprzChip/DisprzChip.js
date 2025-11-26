import React from "react";
import {DisprzChip as DisprzChipHelper, AutomationIdPrefixProvider} from '@disprz/components';
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";

const DisprzChip = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-chip-container">
            <AutomationIdPrefixProvider value="disprz-chip">
                <DisprzChipHelper {...props} />
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    )
}

export default DisprzChip;