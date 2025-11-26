import React, { PropTypes } from "react";
import ModuleVersionCreationView from "./ModuleVersionCreationView";
import ModuleVersionDeletionView from "./ModuleVersionDeletionView";
import AddLearnerToNewVersionView from "./AddLearnerToNewVersionView";
import VersionModalViewType from "../../../model/enum/VersionModalViewType";

const VersioningModalView = (props) => {

    const renderModal = () => {
        switch (props.viewState) {
            case VersionModalViewType.VERSION_CREATION:
                return <ModuleVersionCreationView {...props} />
            case VersionModalViewType.VERSION_DELETION:
                return <ModuleVersionDeletionView {...props} />
            case VersionModalViewType.ADD_LEARNER_TO_NEW_VERSION:
                return <AddLearnerToNewVersionView {...props} />
        }
    }

    return (
        <SkilltronUI.util.LocalizedOverlay ctrCls='full-app-overlay versioning-ctr versioning-overlay-ctr'>
            {renderModal()}
        </SkilltronUI.util.LocalizedOverlay>
    )
}


VersioningModalView.propTypes = {
    viewState: PropTypes.number
};

VersioningModalView.defaultProps = {
    viewState: 0
}

export default VersioningModalView;