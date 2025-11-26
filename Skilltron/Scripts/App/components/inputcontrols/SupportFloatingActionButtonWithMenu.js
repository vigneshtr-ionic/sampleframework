import React, { Component } from "react";
import { UniversalFeedbackWeb } from "./UniversalFeedbackWeb.js";

class SupportFloatingActionButtonWithMenu extends Component {
    constructor(props) {
        super(props);
        this.state = {
            canShowMenu: false,
            canShowFab: true,
            isDragging: false,
            top: window.innerHeight / 2,
            initialMouseY: 0, // To track the initial Y position of the mouse
            initialTop: 0, // To track the initial top position of the FAB
            highlightArea: false, // Track whether the area should be highlighted
            feedbackOptionDirection: 'bottom',
            overlay: false,
        };
        this.universalFeedbackRef = null;
        this.dragStyle = {};
        this.timeouts = {};
        // Set the draggable area's boundaries
        this.draggableAreaTop = 56; // Starting top of the draggable area
        this.draggableAreaBottom = window.innerHeight; // Ending bottom of the draggable area
        this.animationId = null;
    }
    configs = [
        {
            id: 1,
            title: S.getLocaleText(
                "supportFloatingActionButtonWithMenu.universalFeedbackWebTitle"
            ),
            description: S.getLocaleText(
                "supportFloatingActionButtonWithMenu.universalFeedbackWebDescription"
            ),
            icon: "hand-stars",
            onClick: () => this.openUniversalFeedback(),
            visibilityProp: "canShowUniversalFeedback"
        },
        {
            id: 2,
            title: S.getLocaleText(
                "supportFloatingActionButtonWithMenu.freshChatTitle"
            ),
            description: S.getLocaleText(
                "supportFloatingActionButtonWithMenu.freshChatDescription"
            ),
            icon: "head-phones",
            onClick: () => this.openFreshChat(),
            visibilityProp: "canShowChatBot"
        },
    ];

    componentDidMount() {
        document.body.addEventListener("click", this.handleBodyClick);
        this.timeouts.setFcWidgetTimerId = setTimeout(() => {
            if (window.fcWidget) {
                window.fcWidget.on("widget:closed", this.onCloseFreshChat);
            }
        }, 2000);
        window.addEventListener("mousemove", this.onMouseMove);
        window.addEventListener("mouseup", this.onMouseUp);
    }

    componentWillUnmount() {
        window.removeEventListener("mousemove", this.onMouseMove);
        window.removeEventListener("mouseup", this.onMouseUp);
        document.body.removeEventListener("click", this.handleBodyClick);
        Object.keys(this.timeouts).forEach((key) => {
            clearTimeout(this.timeouts[key]);
        });
        cancelAnimationFrame(this.animationId); // Clean up RAF loop
    }

    onMouseDown = (e) => {
        this.setState({
          isDragging: true,
          highlightArea: true, 
          initialMouseY: e.clientY, 
          initialTop: this.state.top,
        });
        
        document.body.style.userSelect = "none"; // Disable text selection during drag
        document.body.style.pointerEvents = "none";  // Disable interactions during drag
    }

    onMouseMove = (e) => {
        const fabHeight = 40;
        if(!this.state.isDragging) return;
  
        this.animationId = requestAnimationFrame(() => {
          const deltaY = e.clientY - this.state.initialMouseY; // Calculate the vertical distance moved
          let newTop = this.state.initialTop + deltaY; // Add the delta to the initial top position
          // Prevent FAB from going off-screen within the draggable area
          newTop = Math.max(this.draggableAreaTop, Math.min(newTop, this.draggableAreaBottom - fabHeight));
          const feedbackOptionDirection = newTop > window.innerHeight / 2 ? "top" : "bottom";
          this.setState({
            top: newTop, feedbackOptionDirection});
        });
    };

    onMouseUp = () => {
        this.setState({
          isDragging: false,
          highlightArea: false, 
        });
        document.body.style.userSelect = "auto";  // Re-enable text selection after drag
        document.body.style.pointerEvents = "auto";  // Re-enable interactions after drag
    };

    setUniversalFeedbackRef = (ref) => {
        this.universalFeedbackRef = ref;
    };

    handleBodyClick = (event) => {
        const menu = document.querySelector(".fab");
        if (menu && !menu.contains(event.target) && this.state.canShowMenu) {
            this.setState({ canShowMenu: false });
        }
    };

    onCloseFreshChat = () => {
        this.setState({ canShowFab: true });
    };

    openFreshChat = () => {
        this.setState({ canShowFab: false, canShowMenu: false });
        if(document.dir==='rtl'){
            const freshchatElem = document.getElementById("fc_frame");
            freshchatElem.style.left = "0";
            freshchatElem.style.marginRight = "auto";
        }
        window.fcWidget?.open();
    };

    openUniversalFeedback = () => {
        this.setState({ canShowMenu: false, overlay: true });
        this.universalFeedbackRef?.open();
    };

    renderChatFab = () => {
        const { highlightArea } = this.state;
        return (
            <div className="fab-container">
                <div className="drag-and-drop" onMouseDown={this.onMouseDown}
                 onClick={(e) => {
                     e.stopPropagation();
                 }}
                >
                    <SkilltronUI.util.Tooltip
                        message={S.getLocaleText("supportFloatingActionButtonWithMenu.dragTooltipText")}
                        position={Skilltron.model.PositionTypes.LEFT}
                        ctrCls={"tooltip-dark"}>
                        <AppIcon  iconCls="drag-and-drop-vertical" isNewIcon={true} /> 
                    </SkilltronUI.util.Tooltip>
                </div>
                
                <div className="fab-icon-container fab-chat" onClick={() => this.toggleFab()}>
                    <div className="fab-svg chat">
                    <AppIcon ctrCls={'chat-fab'} iconCls='chat-fab' isNewIcon={true} />
                </div>
                    <div className="fab-text">
                        {S.getLocaleText("supportFloatingActionButtonWithMenu.feedbackText")}
                    </div> 
                </div>
                <div className={`${highlightArea ? 'draggable-highlight' : ''} draggable-highlight-hover`}></div>
                <div
                    className={`draggable-area ${highlightArea ? 'enable' : ''}`}
                    style={{
                        top: `${this.draggableAreaTop}px`,
                        height: `${this.draggableAreaBottom - this.draggableAreaTop}px`,
                    }}
                ></div>
            </div>
        )
    }

    renderCloseFab = () => {
        return(
            <div className="fab-container">
                <div
                    className={`fab-icon-container ${this.state.feedbackOptionDirection === 'top' ? 'close-container-top':'close-container-bottom'}`}
                    onClick={() => {
                        this.toggleFab();
                    }}
                >
                    <div className="fab-svg fab-close">
                        <AppIcon iconCls='icon-close' isNewIcon={true} />
                        <div>{S.getLocaleText("common.closeButton")}</div>
                    </div>
                </div>
            </div>
        )
    }

    renderFab = () => {
        const {canShowMenu} = this.state;
        return canShowMenu ? this.renderCloseFab() : this.renderChatFab();
    }

    renderFeedbackOptions = () => {
        const {feedbackOptionDirection} = this.state
        return (
            <div className={`feedback-options ${feedbackOptionDirection==='top'?'feedback-options-top':'feeback-options-bottom'}`}>
                {this.configs.map((config) => {
                    if(!this.props[config.visibilityProp]){ 
                        return null;
                    }
                    return [
                        <div
                            key={config.id}
                            className="feedback-option"
                            id={config.id}
                            onClick={config.onClick}
                        >
                            <div className="feedback-options-svg">
                                <AppIcon
                                    iconCls={config.icon}
                                    isNewIcon={true}
                                />
                            </div>
                            <div className="text-container">
                                <p className="feedback-options-title-text">{config.title}</p>
                            </div>
                        </div>,
                        config.id === 1 ? (
                            <div
                                key={`line-${config.id}`}
                                className="line"
                            ></div>
                        ) : null,
                    ];
                })}
            </div>
        );
    };

    toggleFab = () => {
        if (!this.state.isDragging && !this.universalFeedbackRef?.isFormOpen){
            this.setState({
                canShowMenu: !this.state.canShowMenu,
            });
        }
    };

    render() {
        const { canShowMenu, canShowFab, feedbackOptionDirection, top } = this.state;
        const isCustomTrigger = true;
            
        return (
            <div className={`fab`} style={{top: `${top}px`}}>
                    {canShowFab && this.renderFab()}
                    {canShowMenu && this.renderFeedbackOptions()}
                    <div className={`feedback-overlay ${this.state.overlay ? 'visible': ''}`}></div>
                       <div className={`feedback-web ${feedbackOptionDirection === "top" ? "feedback-web-top" : "feedback-web-bottom"}`}>
                            <UniversalFeedbackWeb
                                user={this.props.user}
                                userContext={this.props.userContext}
                                isCustomTrigger={isCustomTrigger}
                                setUniversalFeedbackRef={
                                    this.setUniversalFeedbackRef
                                }
                                onClose={() => this.setState({overlay: false})}
                            />
                       </div>
            </div>
        );
    }
}

export default SupportFloatingActionButtonWithMenu;