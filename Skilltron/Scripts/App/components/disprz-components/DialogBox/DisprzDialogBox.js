import React from "react";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";
import {
    AutomationIdPrefixProvider,
    DisprzDialogBox as DisprzDialogBoxComponent,
    DisprzPortalDomProvider,
} from "@disprz/components";

const DisprzDialogBox = (props) => {
    return (
        <ModuleFederatedReactAdapter>
            <AutomationIdPrefixProvider value="disprz-dialogbox">
                <DisprzPortalDomProvider>
                    <DisprzDialogBoxComponent {...props} />
                </DisprzPortalDomProvider>
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DisprzDialogBox;
