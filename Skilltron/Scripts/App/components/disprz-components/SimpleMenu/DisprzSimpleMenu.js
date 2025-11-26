import React from "react";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";
import {
    AutomationIdPrefixProvider,
    DisprzSimpleMenu as DisprzSimpleMenuComponent,
    DisprzPortalDomProvider,
} from "@disprz/components";

const DisprzSimpleMenu = (props) => {
    return (
        <ModuleFederatedReactAdapter>
            <AutomationIdPrefixProvider value="disprz-dialogbox">
                <DisprzPortalDomProvider>
                    <DisprzSimpleMenuComponent {...props} />
                </DisprzPortalDomProvider>
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DisprzSimpleMenu;
