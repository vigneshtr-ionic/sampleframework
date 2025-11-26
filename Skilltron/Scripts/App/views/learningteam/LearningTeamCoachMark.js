 import React from "react";
import { BrowserStorageItems } from "../../AppHelper";
import { isAdministrator } from "../../model/user/User";

class LearningTeamCoachMark extends React.Component {
    render () {
        const ctrCls = `create-team-tooltip-ctr ${this.props.shouldRenderCoachMark ? "increase-zindex" : "hide-tooltip"}`
        return (
            <div>
                <SkilltronUI.util.Tooltip
                    showTooltip={this.props.shouldRenderCoachMark}
                    hideTooltip={!this.props.shouldRenderCoachMark}
                    rawHtml={this.props.shouldRenderCoachMark ? this.props.renderer() : null}
                    position={Skilltron.model.PositionTypes.BOTTOM}
                    ctrCls={ctrCls}
                >
                    {this.props.children}
                </SkilltronUI.util.Tooltip>
                {this.props.shouldRenderCoachMark && <div className="create-team-coachmark-overlay"></div>}
            </div>
        );
    }

}

LearningTeamCoachMark.propTypes = {
    userContext: React.PropTypes.number
}

export default LearningTeamCoachMark;