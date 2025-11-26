import BetaTag from "../../../components/BetaTag";
import {isActivityBeta} from "../../../helpers/ActivityHelper";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail.corp");

SkilltronUI.view.skilldetail.corp.SelfPacedActivityCard = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        ctrCls: React.PropTypes.string,
        activityData: React.PropTypes.object,
        isDraggable: React.PropTypes.bool,
        renderTickOnActive: React.PropTypes.bool,
        isActive: React.PropTypes.bool,
        onClick: React.PropTypes.func,
        onDragStart: React.PropTypes.func,
    },
    getDefaultProps: function () {
        return {
            ctrCls: "",
            activityData: null,
            isDraggable: false,
            renderTickOnActive: false,
            isActive: false,
            onClick: Utils.emptyFn,
            onDragStart: Utils.emptyFn,
        };
    },

    renderTickMark: function () {
        const { renderTickOnActive, isActive } = this.props;
        const canRenderTick = renderTickOnActive && isActive;
        if (canRenderTick) {
            return (
                <span className="tick">
                    <div className="tick-circle"></div>
                    <div className="tick-stem"></div>
                    <div className="tick-kick"></div>
                </span>
            );
        }
        return "";
    },

    render: function () {
        const {
            activityData,
            isDraggable,
            ctrCls,
            onClick,
            onDragStart,
            isActive,
            user} = this.props;

        const { title, 
                description,
                iconCls, 
                isNewIcon ,
                activityType} = activityData;

        const activeClass = isActive ? "active" : "";

        const betaTag = isActivityBeta(activityType,user) ? <BetaTag tagCls="activity-beta-tag" /> :'';

        return (
            <div
                className={"selfpaced-activity-card {0} {1}".format(
                    activeClass,
                    ctrCls
                )}
                onClick={onClick}
                draggable={isDraggable}
                onDragStart={onDragStart}
            >
                <div className="icon-container">
                    <AppIcon
                        ctrCls="activity-icon"
                        iconCls={iconCls}
                        isNewIcon={isNewIcon}
                    />
                </div>
                <div className="description-container">
                    <div className="activity-title">{title}</div>
                    <div className="activity-desc">{description}</div>
                </div>
                {this.renderTickMark()}
                {betaTag}
            </div>
        );
    },
});