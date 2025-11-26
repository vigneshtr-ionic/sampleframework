import React, { PropTypes } from "react";

const VersionNumberTag = ({ versionNumber, tagCls, uniqueId }) => {
    const tagTitle = S.getLocaleText("versioning.common.versionTagLabel").format(versionNumber)
    const ctrCls = `versioning-ctr version-number-tag ${tagCls}`
    return (
        <SkilltronUI.util.AppTag 
                ctrCls={ctrCls}
                title={tagTitle} 
                uniqueId={uniqueId}
        />
    )
}

VersionNumberTag.propTypes = {
    tagCls: PropTypes.string,
    versionNumber: PropTypes.number,
    uniqueId: PropTypes.string
}
VersionNumberTag.defaultProps = {
    tagCls: "",
    versionNumber: 1,
    uniqueId: ""
};

export default VersionNumberTag;
