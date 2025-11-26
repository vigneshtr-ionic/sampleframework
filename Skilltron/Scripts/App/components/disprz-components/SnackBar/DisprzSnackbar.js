import React, { useEffect, useRef } from "react-library/react";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";
import {
    DisprzSnackbar as DisprzSnackbarComponent,
    AutomationIdPrefixProvider
} from "@disprz/components";

const DisprzSnackbar = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-component">
            <AutomationIdPrefixProvider value="disprz-snackbar">
                <DisprzSnackbarComponent ref={props.snackbarRef} {...props}/>
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DisprzSnackbar;
