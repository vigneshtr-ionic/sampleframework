import React, { Component, PropTypes } from "react";
import "../../../Styles/scss/StarRating.scss";
import withUniqueId from "./hoc/uniqueIdForComponents/withUniqueId";

class Star extends Component {
    render() {
        const {
            isActive,
            onClick,
            onMouseEnter,
            onMouseLeave,
            isAlreadyRated
        } = this.props;

        return (
          <div onClick={onClick} onMouseEnter={onMouseEnter} onMouseLeave={onMouseLeave}>
            <AppIcon
                key={0}
                ctrCls={`star ${isActive ? 'starColor' : "defaultColor"} ${isAlreadyRated ? '' : 'cursor-default'}`}
                iconCls="icon-star-rating"
                isNewIcon={true}
            />
          </div>
        );
    }
    getUniqueId = () => {
        return `star-1743701253327-${this.props.index}`
    }
}

Star.propTypes = {
    index: PropTypes.number.isRequired,
    isActive: PropTypes.bool.isRequired,
    colorIndex: PropTypes.number.isRequired,
    onClick: PropTypes.func.isRequired,
    onMouseEnter: PropTypes.func.isRequired,
    onMouseLeave: PropTypes.func.isRequired,
};

export default withUniqueId(Star);
