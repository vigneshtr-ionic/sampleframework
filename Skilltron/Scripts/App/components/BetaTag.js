import React, {PropTypes} from "react";

const BetaTag = ({ tagCls, uniqueId }) => {

    return (
            <div className = {`beta-tag ${tagCls}`} title={S.getLocaleText("common.betaTag")} data-dz-unique-id={uniqueId ? `beta-tag-1743750015478-${uniqueId}` : undefined}>
                {S.getLocaleText("common.betaTag")}
            </div>
        )
}

BetaTag.propTypes = {
    tagCls:PropTypes.string,
    uniqueId: PropTypes.string
}
BetaTag.defaultProps = {
    tagCls:"",
    uniqueId: ""
  };

export default BetaTag;
