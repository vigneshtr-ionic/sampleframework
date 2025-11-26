import React, { PropTypes } from "react";

const NewTag = ({ tagCls, tagValue }) => {

    return (
        <div className={`new-tag ${tagCls}`}>
            <span className="new-tag-text">
                {tagValue}
            </span>
        </div>
    )
}

NewTag.propTypes = {
    tagCls: PropTypes.string,
    tagValue: PropTypes.string
}
NewTag.defaultProps = {
    tagCls: "",
    tagValue: S.getLocaleText("common.newTag")
};

export default NewTag;
