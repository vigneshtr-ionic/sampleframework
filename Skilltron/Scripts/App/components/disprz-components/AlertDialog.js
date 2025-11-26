import React from "react";
import ModuleFederatedReactAdapter from "../ModuleFederatedReactAdapter";
import {AutomationIdPrefixProvider, DisprzAlertDialog, DisprzPortalDomProvider} from "@disprz/components";

const AlertDialog = (props) => {
    return (
        <ModuleFederatedReactAdapter>
            <AutomationIdPrefixProvider value="disprz-alertdialog">
                <DisprzPortalDomProvider>
                    <DisprzAlertDialog {...props} />
                </DisprzPortalDomProvider>
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default AlertDialog;
