import React, { Component } from 'react';

class CollapsibleText extends Component {
    constructor(props) {
        super(props);
        this.textContainerRef = null;
        this.hiddenTextContainerRef = null;
        this.state = {
            expanded: false,
            canShowActionText: false,
            canShowHiddenTextElement: props.sanitizeText
        };
    }

    componentDidMount () {
        // If the height of the text element is larger than the (maxLinesToShow) times of lineheight show See More action
        this.calculateAndSetSeeMoreState();
    }

    calculateAndSetSeeMoreState () {
        let canShowSeeMore = false;
        const { maxLinesToShow, sanitizeText } = this.props;
        const container = sanitizeText ? this.hiddenTextContainerRef : this.textContainerRef;

        // Add maxLinesToShow css variable to text container
        this.textContainerRef?.style?.setProperty("--maxLinesToShow", maxLinesToShow);
    
        if (container) {
            // Get line height of the element
            const lineHeight = parseInt(window.getComputedStyle(container).lineHeight);

            // Get height of the element
            const height = container.clientHeight;

            // If height is larger than the line height * maxLinesToShow, then we can show see more button 
            canShowSeeMore = (height > (lineHeight * maxLinesToShow));

            // If sanitize text is true clear the hidden text element content
            if (sanitizeText) {
                container.innerHTML = ""
            }
        }

        this.setState({
            canShowActionText: canShowSeeMore,
            canShowHiddenTextElement: false
        })
    }

    toggleContent () {
        this.setState(prevState => ({
            expanded: !prevState.expanded
        }));
    }

    renderSanitizedText () {
        const { text = "", textCtrCls } = this.props;
        const { canShowHiddenTextElement, canShowActionText } = this.state;
        const classToAdd = canShowActionText ? "large-text" : "";
        const sanitizedText = text.sanitizeForXSS();
        return (
            <div className='sanitized-text-ctr'>
                <span
                    ref={ref => this.textContainerRef = ref}
                    className={`${classToAdd} ${textCtrCls}`}
                    dangerouslySetInnerHTML={{__html: sanitizedText}}/>
                {/* Render additional span with sanitized text as content to calculate the height of the element */}
                {canShowHiddenTextElement && (
                    <span 
                        ref={ref => this.hiddenTextContainerRef = ref}
                        className={`${textCtrCls} hide-element`}>
                            {sanitizedText}
                    </span>
                )}
            </div>
        )
    }

    renderText () {
        const { text = "", sanitizeText, textCtrCls } = this.props;
        const classToAdd = this.state.canShowActionText ? "large-text" : "";

        if (sanitizeText) {
            return this.renderSanitizedText();
        } else {
            return (
                <div className={`${classToAdd} ${textCtrCls}`} ref={ref => this.textContainerRef = ref}>
                    {text}
                </div>
            )
        }
    }

    render() {
        const { expanded, canShowActionText } = this.state;
        const { showMoreText, showLessText, ctrCls } = this.props;
        const actionText = expanded ? showLessText : showMoreText;

        return (
            <div className={`collapsible-text-ctr ${ctrCls} ${expanded ? "expanded" : ""}`}>
                {this.renderText()}
                {canShowActionText && (
                    <span className='action-text' onClick={() => this.toggleContent()}>
                        {actionText}
                    </span>
                )}
            </div>
        );
    }
}

CollapsibleText.propTypes = {
    text: React.PropTypes.string,
    ctrCls: React.PropTypes.string,
    textCtrCls: React.PropTypes.string,
    showLessText: React.PropTypes.string,
    showMoreText: React.PropTypes.string,
    sanitizeText: React.PropTypes.bool,
    maxLinesToShow: React.PropTypes.number
}

CollapsibleText.defaultProps = {
    text: "",
    ctrCls: "",
    textCtrCls: "",
    sanitizeText: false,
    showLessText: S.getLocaleText("common.showLessText"),
    showMoreText: S.getLocaleText("common.showMoreText"),
    maxLinesToShow: 1
}

export default CollapsibleText;
