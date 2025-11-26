import React from "react";
import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";
import {
    AutomationIdPrefixProvider,
    DisprzCheckbox as DisprzCheckboxComponent,
} from "@disprz/components";

const DisprzCheckbox = (props) => {
    return (
        <ModuleFederatedReactAdapter ctrCls="disprz-component-checkbox">
            <AutomationIdPrefixProvider value="disprz-checkbox">
                <DisprzCheckboxComponent {...props} />
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DisprzCheckbox;
