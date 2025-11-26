import React, { Component } from "react";

class TooltipOnLargeText extends Component {
    constructor(props) {
        super(props);
        this.state = {
            disableTooltip: true,
        };
    }

    componentDidMount() {
        this.checkForTextOverflow();
    }

    /**
     * Checks whether text has overflowed its container.
     */
    checkForTextOverflow = () => {
        const element = this.currentRef;
        const boundingClientRect = element.getBoundingClientRect();
        const isVerticalOverflow =
            boundingClientRect.height < element.scrollHeight;
        const disableTooltip = !isVerticalOverflow;
        this.setState({ disableTooltip });
    };

    render() {
        const { message, position, ctrCls, textCls } = this.props;
        const { disableTooltip } = this.state;

        return (
            <SkilltronUI.util.Tooltip
                message={message}
                position={position}
                ctrCls={ctrCls}
                hideTooltip={disableTooltip}
            >
                <span
                    className={textCls}
                    ref={(element) => (this.currentRef = element)}
                >
                    {message}
                </span>
            </SkilltronUI.util.Tooltip>
        );
    }
}

TooltipOnLargeText.propTypes = {
    message: React.PropTypes.string.isRequired,
    position: React.PropTypes.string,
    ctrCls: React.PropTypes.string,
    textCls: React.PropTypes.string.isRequired,
};

export default TooltipOnLargeText;
