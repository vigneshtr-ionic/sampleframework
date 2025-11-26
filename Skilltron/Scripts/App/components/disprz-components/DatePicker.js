import React from "react";
import ModuleFederatedReactAdapter from "../ModuleFederatedReactAdapter";
import {
    AutomationIdPrefixProvider,
    DisprzDatePicker,
} from "@disprz/components";

const DatePicker = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-component">
            <AutomationIdPrefixProvider value="disprz-datepicker">
                <DisprzDatePicker {...props} />
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DatePicker;
