Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.TooltipOnDisabledWrapper = class TooltipOnDisabledWrapper extends React.Component {
    static propTypes = {
        canShowTooltip: React.PropTypes.bool.isRequired,
        tooltipMessage: React.PropTypes.string,
        containerRef: React.PropTypes.func, // Optional: only needed if your Tooltip requires a ref
        ctrCls: React.PropTypes.string,
        children: React.PropTypes.element.isRequired,
        position: React.PropTypes.string
    };

    render() {
        const { canShowTooltip, tooltipMessage, containerRef, children, ctrCls, position } = this.props;

        if (canShowTooltip && tooltipMessage) {
            return (
                <SkilltronUI.util.Tooltip
                    message={tooltipMessage}
                    containerRef={containerRef}
                    position={position}
                    dynamicPosition={true}
                    ctrCls={ctrCls}
                >
                    <div ref={containerRef}>
                        {children}
                    </div>
                </SkilltronUI.util.Tooltip>
            );
        }

        return (
            <div ref={containerRef}>
                {children}
            </div>
        );
    }
};
