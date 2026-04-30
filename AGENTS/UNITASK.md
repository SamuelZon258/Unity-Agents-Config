# UNITASK编码规范

1. .Forget() 只存在于 UniTask或UniTaskVoid，不存在于 UniTask<T>。要么改用非泛型版本，要么用 _ = task 丢弃结果。