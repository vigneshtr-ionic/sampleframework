import React from 'react'

const BuzzPostModuleTag = ({buzz}) => {

  const getUniqueId = () => {
    return `buzz-post-module-tag-1744022333375-${buzz.buzzPostId}`
  }

  return (
    <div className="buzz-module-ctr" data-dz-unique-Id={getUniqueId()}>
        <div className="buzz-module-thumbnail-ctr" style={{ backgroundImage: 'url({0})'.format(buzz.contextImage) }}></div>
        <div className="buzz-module-info-ctr">
            <span className="buzz-module-title">{buzz.contextName}</span>
        </div>
    </div>
  )
}

export default BuzzPostModuleTag