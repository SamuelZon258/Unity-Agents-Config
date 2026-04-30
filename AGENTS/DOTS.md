# DOTS编码规范

1. 只要俩个Job中有任意一个组件或Buffer是一样的 就不能使用JobHandle.CombineDependencie混合Job运行,对同一组件的竞态写入或读取编译器会报错。
2. 新版本Entities.ForEach已经废弃了,使用IJobEntity替代。
3. ECS 组件写回规则 (Component Write-back via ECB)
  场景：在 Job 中通过 EntityCommandBuffer (ECB) 实例化新实体，并将该实体的引用（Entity ID）存回当前逻辑实体的组件时。
  要求：**不能**以 ref 方式传入，也必须显式调用 Ecb.SetComponent(sortKey, entity, data)。
  原因：Job 内部对 ref 的修改仅在当前 Job 内存块中有效。由于 ECB 是延迟执行的，如果不手动 SetComponent 到 ECB 队列中，其他后续依赖该组件的系统（或者下一帧的逻辑）将无法及时获取到更新后的实体的引用，导致逻辑断层。
4. 若要在实例化后立即在后续逻辑中使用该引用，请考虑将实例化逻辑移至主线程 EntityManager 操作，或确保通过 ECB 并在 Playback 后读取。
5. DOTS 结构体的 readonly 方法中，不能通过 this 间接访问非 readonly 属性（即带 body 的 property getter），否则会产生 this 隐式拷贝并触发 CS8656 编译警告，必须直接访问字段或 BlobAsset 的 .Value 。