import ModuleFederatedReactAdapter from "../../ModuleFederatedReactAdapter";
import {
    DisprzLabel as DisprzLabelComponent,
    AutomationIdPrefixProvider
} from "@disprz/components";

const DisprzLabel = (props) => {
    return (
        <ModuleFederatedReactAdapter>
            <AutomationIdPrefixProvider value="disprz-label">
                <DisprzLabelComponent {...props}/>
            </AutomationIdPrefixProvider>
        </ModuleFederatedReactAdapter>
    );
};

export default DisprzLabel;
