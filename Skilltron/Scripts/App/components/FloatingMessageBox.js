import PropTypes from 'prop-types';

class FloatingMessageBox extends React.Component {

    constructor(props) {
        super(props);
        this.state = {
            displayDefinition: false
        }
    }

    renderIcon = () => {
        const { type } = this.props;
        return (
            <div className="icon-ctr">
                <AppIcon
                    ctrCls="icon-controller"
                    iconCls={`icon-${type}-toast`}
                    isNewIcon={true} />
            </div>
        );
    }

    renderIconWithDefinition = () => {
        return (
            <div
                onMouseEnter={() => {
                    this.setState({ displayDefinition: true })
                }}
                onMouseLeave={() => {
                    this.setState({ displayDefinition: false })
                }}
            >
                {this.renderIcon()}
                {this.state.displayDefinition ? (
                    <div>
                        <div className="icon-pointer"></div>
                        {this.renderDefinition()}
                    </div>
                ) : null}
            </div>
        )
    }

    renderDefinition = () => {
        const { definitionTitle, definition } = this.props;
        return (
            <div className="defintion-container">
                {this.renderTitle(definitionTitle, true)}
                {this.renderContent(definition, true)}
            </div>
        )
    }

    renderTitle = (title, isDefinition = false) => {
        return (
            <span className={`title ${isDefinition ? 'definition' : ''}`}>{title}</span>
        )
    }

    renderContent = (body, isDefinition = false) => {
        return (
            <span className={`message ${isDefinition ? 'definition' : ''}`}>{body}</span>
        )
    }

    render() {
        const { ctrCls, type, messageTitle, message, includeDefinition } = this.props;
        return (
            <div className={`floating-message-container ${type} ${ctrCls}`} >
                {includeDefinition ? this.renderIconWithDefinition() : this.renderIcon()}
                <div className="floating-message-content">
                    {messageTitle && this.renderTitle(messageTitle)}
                    {this.renderContent(message)}
                </div>
            </div>
        )
    }
}

FloatingMessageBox.propTypes = {
  /**
   * CSS of the floating message
   */
  ctrCls: PropTypes.string.isRequired,

  /**
   * Type of the floating message
   */
  type: PropTypes.oneOf(['info']).isRequired,

  /**
   * Title of the floating message
   */
  messageTitle: PropTypes.string.isRequired,

  /**
   * Message of the floating message
   */
  message: PropTypes.string.isRequired,

  /**
   * Message of the floating message
   */
  includeDefinition: PropTypes.bool.isRequired,

  /**
   * Definition / more info of the floating message
   */
  definitionTitle: PropTypes.string.isRequired,

  /**
   * Definition / more info of the floating message
   */
  definition: PropTypes.string.isRequired,
};


FloatingMessageBox.defaultProps = {
    ctrCls: '',
    type: 'info',
    messageTitle: '',
    message: '',
    includeDefinition: false,
    definitionTitle: '',
    definition: ''
}

export default FloatingMessageBox;