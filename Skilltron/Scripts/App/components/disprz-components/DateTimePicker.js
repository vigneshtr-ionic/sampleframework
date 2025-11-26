import React from "react";
import ModuleFederatedReactAdapter from "../ModuleFederatedReactAdapter";
import {
    AutomationIdPrefixProvider,
    DateTimePicker as DisprzDatePicker,
} from "@disprz/components";

const DateTimePicker = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-component">
            <AutomationIdPrefixProvider value="disprz-datepicker-v2">
                <DisprzDatePicker {...props} />
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DateTimePicker;
