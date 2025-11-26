import React from "react";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";
import {
    AutomationIdPrefixProvider,
    DisprzBanner as DisprzBannerComponent,
} from "@disprz/components";

const DisprzBanner = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-component-banner">
            <AutomationIdPrefixProvider value="disprz-banner">
                <DisprzBannerComponent {...props} />
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DisprzBanner;
